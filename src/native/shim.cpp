#include "vaemur/src/native/shim.h"
#include "tray.h"
#include "vaemur/src/native.cxx.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDateTime>
#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QFileInfo>
#include <QtCore/QLocale>
#include <QtCore/QProcess>
#include <QtCore/QSocketNotifier>
#include <QtCore/QStandardPaths>
#include <QtCore/QVariantMap>
#include <QtCore/QtEndian>
#include <QtDBus/QDBusConnection>
#include <QtDBus/QDBusConnectionInterface>
#include <QtDBus/QDBusMessage>
#include <QtDBus/QDBusMetaType>
#include <QtDBus/QDBusPendingCallWatcher>
#include <QtDBus/QDBusPendingReply>
#include <QtDBus/QDBusServiceWatcher>
#include <QtGui/QImage>
#include <QtGui/QMouseEvent>
#include <QtGui/QWheelEvent>
#include <QtGui/QPointingDevice>
#include <QtQuick/QQuickWindow>

#include <cerrno>
#include <cstdint>
#include <cstring>
#include <ctime>
#include <malloc.h>
#include <sys/timerfd.h>
#include <unistd.h>
#include <utility>
#include <vector>

namespace {
const QString kService = QStringLiteral("io.github.budsft.vaemur");
const QString kAppIcon = QStringLiteral("io.github.budsft.vaemur");
const QString kLogo = QStringLiteral(":/qt/qml/io/github/budsft/vaemur/assets/icons/vaemur.png");
const QString kAssets = QStringLiteral(":/qt/qml/io/github/budsft/vaemur/assets/");
QString g_startView;
bool g_ownsService = false;

// The resource for a chime name: "classic" is the original WAV, the rest
// are Ogg Vorbis files made by scripts/make-sounds.py.
QString chimeResource(const QString &name)
{
    if (!name.isEmpty() && name != QLatin1String("classic")) {
        const QString ogg = kAssets + QStringLiteral("sounds/") + name + QStringLiteral(".ogg");
        if (QFile::exists(ogg))
            return ogg;
    }
    return kAssets + QStringLiteral("chime.wav");
}

// Players run as separate processes and cannot read Qt resources: copy the
// chime to the runtime dir once (again if a new build changed it).
QString chimeFile(const QString &name)
{
    const QString res = chimeResource(name);
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    const QString file = QDir(dir.isEmpty() ? QDir::tempPath() : dir)
                             .filePath(QStringLiteral("vaemur-") + QFileInfo(res).fileName());
    if (QFileInfo(file).size() != QFileInfo(res).size()) {
        QFile::remove(file);
        QFile::copy(res, file);
        QFile::setPermissions(file, QFile::ReadOwner | QFile::WriteOwner);
    }
    return file;
}

// Starts the first available player on `name`'s chime. Returns null when
// there is none.
QProcess *startChime(QObject *parent, const QString &name)
{
    for (const char *player : {"pw-play", "paplay", "aplay"}) {
        const QString exe = QStandardPaths::findExecutable(QString::fromLatin1(player));
        if (exe.isEmpty())
            continue;
        // aplay knows only WAV.
        const bool wavOnly = qstrcmp(player, "aplay") == 0;
        // Tag the stream as a notification so the desktop's notification
        // volume (Plasma's "Notification Sounds" slider) applies to it;
        // pw-play otherwise plays as Music. aplay has no role.
        QStringList args;
        if (qstrcmp(player, "pw-play") == 0)
            args << QStringLiteral("--media-role") << QStringLiteral("Notification");
        else if (qstrcmp(player, "paplay") == 0)
            args << QStringLiteral("--property=media.role=event");
        args << chimeFile(wavOnly ? QStringLiteral("classic") : name);
        auto *proc = new QProcess(parent);
        proc->start(exe, args);
        return proc;
    }
    return nullptr;
}

void closeNotification(uint id, QDBus::CallMode mode = QDBus::NoBlock)
{
    auto msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("/org/freedesktop/Notifications"),
        QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("CloseNotification"));
    msg << id;
    QDBusConnection::sessionBus().call(msg, mode, 500);
}

// Notifications outlive execSelf(): it leaves them here as "id=timer,..."
// for the new image, so their buttons keep working.
const char kAlertsEnv[] = "VAEMUR_ALERTS";

QString fromRust(const rust::String &s)
{
    return QString::fromUtf8(s.data(), static_cast<qsizetype>(s.size()));
}
}

// ===========================================================================
// Integration (shared by the UI and background modes)
// ===========================================================================

Integration::Integration(QObject *parent)
    : QObject(parent)
{
    m_chimeGap.setSingleShot(true);
    connect(&m_chimeGap, &QTimer::timeout, this, &Integration::playChimeOnce);

    m_timerFd = ::timerfd_create(CLOCK_REALTIME, TFD_NONBLOCK | TFD_CLOEXEC);
    if (m_timerFd >= 0) {
        m_dueNotifier = new QSocketNotifier(m_timerFd, QSocketNotifier::Read, this);
        connect(m_dueNotifier, &QSocketNotifier::activated, this, [this] {
            uint64_t expirations = 0;
            // ECANCELED means the wall clock jumped (manual change, NTP
            // step): that is a reason to re-check too.
            while (::read(m_timerFd, &expirations, sizeof expirations) < 0 && errno == EINTR) {
            }
            Q_EMIT due();
        });
    }

    auto bus = QDBusConnection::sessionBus();
    if (g_ownsService)
        bus.registerObject(QStringLiteral("/"), this, QDBusConnection::ExportScriptableSlots);
    const QString fdo = QStringLiteral("org.freedesktop.Notifications");
    const QString path = QStringLiteral("/org/freedesktop/Notifications");
    bus.connect(fdo, path, fdo, QStringLiteral("ActionInvoked"), this,
                SLOT(onNotificationAction(uint, QString)));
    bus.connect(fdo, path, fdo, QStringLiteral("ActivationToken"), this,
                SLOT(onActivationToken(uint, QString)));
    bus.connect(fdo, path, fdo, QStringLiteral("NotificationClosed"), this,
                SLOT(onNotificationClosed(uint, uint)));
    // A restarted notification server counts its ids from 1 again: ours
    // would name other applications' notifications.
    auto *server = new QDBusServiceWatcher(fdo, bus, QDBusServiceWatcher::WatchForUnregistration, this);
    connect(server, &QDBusServiceWatcher::serviceUnregistered, this, [this] {
        m_notifications.clear();
        updateAlertsOpen();
    });

    const QStringList alerts = qEnvironmentVariable(kAlertsEnv).split(QLatin1Char(','), Qt::SkipEmptyParts);
    qunsetenv(kAlertsEnv);
    for (const QString &alert : alerts)
        m_notifications.insert(alert.section(QLatin1Char('='), 0, 0).toUInt(),
                               alert.section(QLatin1Char('='), 1, 1).toInt());
    updateAlertsOpen();

    // Nobody is left to answer the buttons after a real quit.
    connect(qApp, &QCoreApplication::aboutToQuit, this, [this] {
        for (auto it = m_notifications.cbegin(); it != m_notifications.cend(); ++it) {
            if (it.value() >= 0)
                closeNotification(it.key(), QDBus::Block);
        }
        m_notifications.clear();
    });
}

Integration::~Integration()
{
    if (m_timerFd >= 0)
        ::close(m_timerFd);
}

void Integration::armDue(double epochMs)
{
    if (m_timerFd < 0)
        return;
    itimerspec spec{};
    if (epochMs > 0) {
        const auto ms = static_cast<int64_t>(epochMs);
        spec.it_value.tv_sec = ms / 1000;
        spec.it_value.tv_nsec = (ms % 1000) * 1000000;
        if (spec.it_value.tv_sec == 0 && spec.it_value.tv_nsec == 0)
            spec.it_value.tv_nsec = 1; // zero would disarm
    }
    ::timerfd_settime(m_timerFd, TFD_TIMER_ABSTIME | TFD_TIMER_CANCEL_ON_SET, &spec, nullptr);
}

void Integration::notify(const QString &summary, const QString &body, int timerId)
{
    QDBusMessage msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("/org/freedesktop/Notifications"),
        QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("Notify"));
    QVariantMap hints;
    hints.insert(QStringLiteral("desktop-entry"), kService);
    hints.insert(QStringLiteral("urgency"), QVariant::fromValue<uchar>(1));
    hints.insert(QStringLiteral("category"), QStringLiteral("x-kde.timer"));
    QStringList actions{QStringLiteral("default"), QStringLiteral("Show")};
    if (timerId >= 0)
        actions << QStringLiteral("snooze-1") << QStringLiteral("+1 min")
                << QStringLiteral("snooze-5") << QStringLiteral("+5 min")
                << QStringLiteral("dismiss") << QStringLiteral("Dismiss");
    // 0: a finished timer's stays up until something is done about it. -1:
    // the desktop's usual time, for a repeating timer's round.
    const int expires = timerId >= 0 ? 0 : -1;
    msg << QStringLiteral("Vaemur") << uint(0) << kAppIcon << summary << body << actions << hints << expires;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, timerId](QDBusPendingCallWatcher *w) {
        QDBusPendingReply<uint> reply = *w;
        w->deleteLater();
        if (!reply.isValid())
            return;
        if (timerId >= 0 && !isFinished(timerId)) {
            closeNotification(reply.value()); // dealt with in the meantime
            return;
        }
        m_notifications.insert(reply.value(), timerId);
        updateAlertsOpen();
    });
}

bool Integration::isFinished(int timerId) const
{
    return m_finishedTimers.split(QLatin1Char(',')).contains(QString::number(timerId));
}

void Integration::setFinishedTimers(const QString &ids)
{
    const bool changed = m_finishedTimers != ids;
    m_finishedTimers = ids;
    // Even when unchanged: notifications carried over by execSelf() may be
    // for timers dealt with since.
    for (auto it = m_notifications.begin(); it != m_notifications.end();) {
        if (it.value() >= 0 && !isFinished(it.value())) {
            closeNotification(it.key());
            it = m_notifications.erase(it);
        } else {
            ++it;
        }
    }
    if (changed)
        Q_EMIT finishedTimersChanged();
    updateAlertsOpen();
}

void Integration::updateAlertsOpen()
{
    bool open = false;
    for (int timerId : std::as_const(m_notifications))
        open = open || timerId >= 0;
    if (open == m_alertsOpen)
        return;
    m_alertsOpen = open;
    Q_EMIT alertsOpenChanged();
}

void Integration::onNotificationClosed(uint id, uint reason)
{
    const auto it = m_notifications.constFind(id);
    if (it == m_notifications.cend())
        return;
    // 1, expired: Plasma keeps those in its history, where Show still works.
    if (reason == 1 && it.value() < 0)
        return;
    m_notifications.erase(it);
    updateAlertsOpen();
}

void Integration::playChime(const QString &chime)
{
    m_chimesLeft = 2;
    m_oneShotChime = chime;
    if (!m_chimeProc && !m_chimeGap.isActive())
        playChimeOnce();
}

void Integration::setRinging(bool ringing)
{
    if (m_ringing == ringing)
        return;
    m_ringing = ringing;
    if (ringing) {
        if (!m_chimeProc && !m_chimeGap.isActive())
            playChimeOnce();
    } else {
        stopChime();
    }
    Q_EMIT ringingChanged();
}

void Integration::setChime(const QString &chime)
{
    if (m_chime == chime)
        return;
    m_chime = chime;
    Q_EMIT chimeChanged();
}

void Integration::previewChime(const QString &chime)
{
    if (m_previewProc) {
        m_previewProc->kill();
        m_previewProc->waitForFinished(200);
    }
    QProcess *proc = startChime(this, chime);
    if (!proc)
        return;
    m_previewProc = proc;
    connect(proc, &QProcess::finished, proc, &QObject::deleteLater);
    connect(proc, &QProcess::errorOccurred, proc, [proc](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            proc->deleteLater();
    });
}

void Integration::stopChime()
{
    m_chimesLeft = 0;
    m_chimeGap.stop();
    if (m_chimeProc) {
        m_chimeProc->kill();
        m_chimeProc->waitForFinished(500);
    }
}

void Integration::playChimeOnce()
{
    if (!m_ringing && m_chimesLeft-- <= 0)
        return;
    QProcess *proc = startChime(this, m_ringing ? m_chime : m_oneShotChime);
    if (!proc)
        return;
    m_chimeProc = proc;
    connect(proc, &QProcess::finished, this, [this, proc](int, QProcess::ExitStatus status) {
        proc->deleteLater();
        m_chimeProc = nullptr;
        if (status != QProcess::NormalExit)
            return; // stopped on purpose
        if (m_ringing)
            m_chimeGap.start(900); // a breath between rings
        else
            playChimeOnce();
    });
    connect(proc, &QProcess::errorOccurred, this, [this, proc](QProcess::ProcessError error) {
        if (error != QProcess::FailedToStart)
            return; // finished() follows and cleans up
        proc->deleteLater();
        m_chimeProc = nullptr;
    });
}

void Integration::onActivationToken(uint id, const QString &token)
{
    if (m_notifications.contains(id))
        qputenv("XDG_ACTIVATION_TOKEN", token.toUtf8());
}

void Integration::onNotificationAction(uint id, const QString &action)
{
    const auto it = m_notifications.constFind(id);
    if (it == m_notifications.cend())
        return;
    const int timerId = it.value();
    m_notifications.erase(it);
    if (action == QLatin1String("default"))
        Q_EMIT activateRequested();
    else if (action == QLatin1String("dismiss"))
        Q_EMIT dismissRequested(timerId);
    else if (action.startsWith(QLatin1String("snooze-")))
        Q_EMIT snoozeRequested(timerId, action.mid(7).toInt() * 60000);
    updateAlertsOpen();
}

void Integration::Activate(const QString &activationToken)
{
    if (!activationToken.isEmpty())
        qputenv("XDG_ACTIVATION_TOKEN", activationToken.toUtf8());
    Q_EMIT activateRequested();
}

bool Integration::trayVisible() const
{
    return m_tray && m_tray->isVisible();
}

void Integration::setTrayVisible(bool visible)
{
    if (visible == trayVisible())
        return;
    if (!m_tray) {
        m_tray = new StatusNotifierItem(this);
        m_tray->setToolTip(m_trayToolTip);
        connect(m_tray, &StatusNotifierItem::activated, this, &Integration::trayActivated);
        connect(m_tray->menu(), &DBusMenu::aboutToShow, this, &Integration::rebuildTrayMenu);
        connect(m_tray->menu(), &DBusMenu::triggered, this, &Integration::onTrayMenuTriggered);
    }
    if (visible)
        rebuildTrayMenu();
    m_tray->setVisible(visible);
    Q_EMIT trayVisibleChanged();
}

namespace {
enum TrayMenuId { MenuOpen = 1, MenuDismissAll, MenuQuit, MenuTimersSeparator, MenuQuitSeparator, MenuFirstTimer = 100 };
}

void Integration::rebuildTrayMenu()
{
    if (!m_tray)
        return;
    Q_EMIT trayMenuAboutToShow(); // the owner calls setTrayTimers now
    QList<DBusMenu::Item> items;
    items.append({MenuOpen, QStringLiteral("Open Vaemur"), QStringLiteral("window-restore"), true});
    int done = 0, n = 0;
    const QStringList lines = m_trayTimers.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    if (!lines.isEmpty())
        items.append({MenuTimersSeparator, {}, {}, true});
    for (const QString &line : lines) {
        const QStringList parts = line.split(QLatin1Char('\t'));
        const qint64 end = parts.value(1).toLongLong();
        const QString step = parts.value(2);
        QString text = parts.value(0);
        if (!step.isEmpty()) {
            text += QStringLiteral(" · ") + step; // a routine: its step ends soon
        } else if (end > 0) {
            text += QStringLiteral(" · ends ")
                    + QLocale().toString(QDateTime::fromMSecsSinceEpoch(end).time(), QLocale::ShortFormat);
        } else {
            text += QStringLiteral(" · done");
            ++done;
        }
        // Each opens the window, where the timer is.
        items.append({MenuFirstTimer + n++, text,
                      end > 0 ? QStringLiteral("chronometer") : QStringLiteral("notifications"), true});
    }
    if (done > 0)
        items.append({MenuDismissAll, done > 1 ? QStringLiteral("Dismiss all (%1)").arg(done) : QStringLiteral("Dismiss"),
                      QStringLiteral("dialog-ok-apply"), true});
    items.append({MenuQuitSeparator, {}, {}, true});
    items.append({MenuQuit, QStringLiteral("Quit Vaemur"), QStringLiteral("application-exit"), true});
    m_tray->menu()->setItems(items);
}

void Integration::onTrayMenuTriggered(int id)
{
    if (id == MenuDismissAll)
        Q_EMIT dismissRequested(-1);
    else if (id == MenuQuit)
        Q_EMIT quitRequested();
    else if (id == MenuOpen || id >= MenuFirstTimer)
        Q_EMIT activateRequested();
}

void Integration::setTrayToolTip(const QString &text)
{
    if (text == m_trayToolTip)
        return;
    m_trayToolTip = text;
    if (m_tray)
        m_tray->setToolTip(text);
    Q_EMIT trayToolTipChanged();
}

void Integration::execSelf(const QStringList &args)
{
    // Hand the single-instance name over cleanly; the new image claims it.
    auto bus = QDBusConnection::sessionBus();
    setTrayVisible(false);
    // The new image takes the ringing over; cut this chime so they never
    // overlap (and so no child is left unreaped).
    stopChime();
    if (g_ownsService)
        bus.unregisterService(kService);

    QStringList alerts;
    for (auto it = m_notifications.cbegin(); it != m_notifications.cend(); ++it)
        alerts << QStringLiteral("%1=%2").arg(it.key()).arg(it.value());
    if (!alerts.isEmpty())
        qputenv(kAlertsEnv, alerts.join(QLatin1Char(',')).toLatin1());

    const QByteArray exe = QFile::encodeName(QCoreApplication::applicationFilePath());
    std::vector<QByteArray> storage{exe};
    for (const QString &a : args)
        storage.push_back(a.toLocal8Bit());
    std::vector<char *> argv;
    for (QByteArray &b : storage)
        argv.push_back(b.data());
    argv.push_back(nullptr);
    ::execv(exe.constData(), argv.data());

    // Still here: exec failed. Keep running as we are.
    qWarning("vaemur: could not restart itself: %s", std::strerror(errno));
    qunsetenv(kAlertsEnv);
    if (g_ownsService)
        bus.registerService(kService);
    if (m_ringing)
        playChimeOnce();
}

// ===========================================================================
// Native (UI mode)
// ===========================================================================

Native::Native(QObject *parent)
    : Integration(parent)
{
}

QString Native::startView() const
{
    return g_startView;
}

QString Native::devCapture() const
{
    return QString::fromUtf8(qgetenv("VAEMUR_CAPTURE"));
}

void Native::applyWindowState(bool skipTaskbar, bool keepAbove)
{
    // On Wayland a client can't ask for these itself, but KWin scripts can
    // set them. A one-shot script is loaded, run and unloaded again.
    auto bus = QDBusConnection::sessionBus();
    const QString kwin = QStringLiteral("org.kde.KWin");
    if (!bus.interface() || !bus.interface()->isServiceRegistered(kwin))
        return;

    const QString dir = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    const QString file = QDir(dir.isEmpty() ? QDir::tempPath() : dir)
                             .filePath(QStringLiteral("vaemur-window-%1.js").arg(QCoreApplication::applicationPid()));
    const QString script = QStringLiteral(
        "for (const w of workspace.windowList()) {\n"
        "  if (w.pid === %1 && w.normalWindow) {\n"
        "    w.skipTaskbar = %2; w.skipPager = %2; w.keepAbove = %3;\n"
        "  }\n"
        "}\n")
        .arg(QCoreApplication::applicationPid())
        .arg(skipTaskbar ? QStringLiteral("true") : QStringLiteral("false"))
        .arg(keepAbove ? QStringLiteral("true") : QStringLiteral("false"));
    {
        QFile f(file);
        if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
            return;
        f.write(script.toUtf8());
    }

    const QString plugin = QStringLiteral("vaemur-window-state");
    const QString scripting = QStringLiteral("org.kde.kwin.Scripting");
    auto unload = QDBusMessage::createMethodCall(kwin, QStringLiteral("/Scripting"), scripting,
                                                 QStringLiteral("unloadScript"));
    unload << plugin;
    bus.call(unload, QDBus::Block, 500);

    auto load = QDBusMessage::createMethodCall(kwin, QStringLiteral("/Scripting"), scripting,
                                               QStringLiteral("loadScript"));
    load << file << plugin;
    const QDBusMessage reply = bus.call(load, QDBus::Block, 1000);
    if (reply.type() == QDBusMessage::ReplyMessage && !reply.arguments().isEmpty()) {
        const int id = reply.arguments().constFirst().toInt();
        if (id >= 0) {
            auto run = QDBusMessage::createMethodCall(kwin, QStringLiteral("/Scripting/Script%1").arg(id),
                                                      QStringLiteral("org.kde.kwin.Script"), QStringLiteral("run"));
            bus.call(run, QDBus::Block, 1000);
        }
    }
    bus.call(unload, QDBus::Block, 500);
    QFile::remove(file);
}

void Native::configureWindow(QObject *window)
{
    if (auto *w = qobject_cast<QQuickWindow *>(window)) {
        w->setPersistentGraphics(false);
        w->setPersistentSceneGraph(false);
    }
}

void Native::devPointer(QObject *window, int kind, qreal x, qreal y, int button)
{
    auto *win = qobject_cast<QQuickWindow *>(window);
    if (!win || devCapture().isEmpty())
        return;
    static Qt::MouseButtons held;
    const Qt::MouseButton b = button == 2 ? Qt::RightButton : Qt::LeftButton;
    const QEvent::Type type = kind == 0 ? QEvent::MouseButtonPress
                              : kind == 1 ? QEvent::MouseMove
                                          : QEvent::MouseButtonRelease;
    if (kind == 0)
        held |= b;
    else if (kind == 2)
        held &= ~b;
    static quint64 stamp = 1000;
    stamp += 40;
    const QPointF pos(x, y);
    if (kind == 0) {
        // Arrive first, as a real pointer would (hover handlers, grabs).
        QMouseEvent hover(QEvent::MouseMove, pos, pos, win->mapToGlobal(pos), Qt::NoButton, held & ~b,
                          Qt::NoModifier, QPointingDevice::primaryPointingDevice());
        hover.setTimestamp(stamp - 20);
        QCoreApplication::sendEvent(win, &hover);
    }
    QMouseEvent ev(type, pos, pos, win->mapToGlobal(pos), kind == 1 ? Qt::NoButton : b, held, Qt::NoModifier,
                   QPointingDevice::primaryPointingDevice());
    ev.setTimestamp(stamp);
    QCoreApplication::sendEvent(win, &ev);
}

void Native::devWheel(QObject *window, qreal x, qreal y, int deltaY)
{
    auto *win = qobject_cast<QQuickWindow *>(window);
    if (!win || devCapture().isEmpty())
        return;
    const QPointF pos(x, y);
    QWheelEvent ev(pos, win->mapToGlobal(pos), QPoint(), QPoint(0, deltaY), Qt::NoButton, Qt::NoModifier,
                   Qt::NoScrollPhase, false);
    QCoreApplication::sendEvent(win, &ev);
}

void Native::releaseMemory(QObject *window)
{
    if (auto *w = qobject_cast<QQuickWindow *>(window))
        w->releaseResources();
    ::malloc_trim(0);
}

void Native::enterBackground()
{
    execSelf({QStringLiteral("--background")});
}

void Native::restart()
{
    execSelf({});
}

bool vaemurNativeInit(const QString &startView)
{
    auto bus = QDBusConnection::sessionBus();
    if (bus.isConnected()) {
        if (!bus.registerService(kService)) {
            // Another Vaemur owns the name: ask it to show itself, then leave.
            auto msg = QDBusMessage::createMethodCall(kService, QStringLiteral("/"), kService,
                                                      QStringLiteral("Activate"));
            msg << QString::fromUtf8(qgetenv("XDG_ACTIVATION_TOKEN"));
            bus.call(msg, QDBus::Block, 3000);
            return false;
        }
        g_ownsService = true;
    }
    g_startView = startView;
    return true;
}

// ===========================================================================
// Background mode
// ===========================================================================

Background::Background(QObject *parent)
    : Integration(parent)
{
    m_idleQuit.setSingleShot(true);
    connect(&m_idleQuit, &QTimer::timeout, qApp, &QCoreApplication::quit);
    connect(this, &Integration::due, this, &Background::processDue);
    connect(this, &Integration::activateRequested, this, &Background::openWindow);
    connect(this, &Integration::trayActivated, this, &Background::openWindow);
    connect(this, &Integration::trayMenuAboutToShow, this, [this] { setTrayTimers(fromRust(bg_tray_timers())); });
    connect(this, &Integration::quitRequested, this, [this] {
        // Quit for real: no alerts until Vaemur starts again (the timers
        // keep their end times, as with Ctrl+Q in the window).
        setRinging(false);
        QCoreApplication::quit();
    });
    connect(this, &Integration::dismissRequested, this, [this](int timerId) {
        bg_dismiss(timerId);
        update(false);
    });
    connect(this, &Integration::snoozeRequested, this, [this](int timerId, int ms) {
        bg_snooze(timerId, ms);
        armDue(bg_next_due());
        update(false);
    });
    connect(this, &Integration::alertsOpenChanged, this, [this] { update(false); });
    processDue();
}

void Background::processDue()
{
    const rust::Vec<rust::String> finished = bg_process_due();
    QString chime;
    for (const rust::String &line : finished) {
        // summary \t body \t sound \t notify \t dismissId \t chime \t step
        const QStringList parts = fromRust(line).split(QLatin1Char('\t'));
        if (parts.size() < 7)
            continue;
        if (!parts[6].isEmpty()) {
            // A routine stepped on: one soft cue, no notification.
            if (parts[2] == QLatin1String("1"))
                previewChime(parts[5]);
            continue;
        }
        if (parts[3] == QLatin1String("1"))
            notify(parts[0], parts[1], parts[4].toInt());
        if (parts[2] == QLatin1String("1"))
            chime = parts[5];
    }
    if (!chime.isEmpty())
        playChime(chime); // a repeating round; a finish rings below
    armDue(bg_next_due());
    update(!finished.empty());
}

void Background::update(bool justFinished)
{
    setFinishedTimers(fromRust(bg_finished_timers()));
    const int ringing = bg_ringing_count();
    setChime(fromRust(bg_ringing_chime()));
    setRinging(ringing > 0);
    const int running = bg_running_count();
    const QStringList featured = fromRust(bg_featured()).split(QLatin1Char('\t'));
    if (featured.size() >= 2) {
        const QString at = QLocale().toString(QDateTime::fromMSecsSinceEpoch(featured[1].toLongLong()).time(),
                                              QLocale::ShortFormat);
        QString tip = QStringLiteral("%1 ends at %2").arg(featured[0], at);
        if (running > 1)
            tip += QStringLiteral(" · %1 running").arg(running);
        setTrayToolTip(tip);
    } else if (ringing > 0) {
        setTrayToolTip(ringing == 1 ? QStringLiteral("A timer is done")
                                    : QStringLiteral("%1 timers are done").arg(ringing));
    }
    // While ringing, the tray is the way back to the window to dismiss.
    setTrayVisible(running > 0 || ringing > 0);

    // An open notification's buttons need someone to answer them.
    if (running > 0 || ringing > 0 || alertsOpen()) {
        m_idleQuit.stop();
    } else if (!m_idleQuit.isActive() || justFinished) {
        // Linger after a finish so the notification's "Show" still works.
        m_idleQuit.start(justFinished ? 120000 : 1500);
    }
}

void Background::openWindow()
{
    execSelf({});
}

int vaemurRunBackground()
{
    auto bus = QDBusConnection::sessionBus();
    if (bus.isConnected()) {
        if (!bus.registerService(kService))
            return 0; // a window (or another background) is already up
        g_ownsService = true;
    }
    Background background;
    return QCoreApplication::exec();
}

// ===========================================================================
// Tray: D-Bus types
// ===========================================================================

QDBusArgument &operator<<(QDBusArgument &arg, const SniPixmap &p)
{
    arg.beginStructure();
    arg << p.width << p.height << p.bytes;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, SniPixmap &p)
{
    arg.beginStructure();
    arg >> p.width >> p.height >> p.bytes;
    arg.endStructure();
    return arg;
}

QDBusArgument &operator<<(QDBusArgument &arg, const SniToolTip &t)
{
    arg.beginStructure();
    arg << t.iconName << t.image << t.title << t.text;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, SniToolTip &t)
{
    arg.beginStructure();
    arg >> t.iconName >> t.image >> t.title >> t.text;
    arg.endStructure();
    return arg;
}

static SniPixmap toSniPixmap(const QImage &source, int size)
{
    const QImage img = source.scaled(size, size, Qt::KeepAspectRatio, Qt::SmoothTransformation)
                           .convertToFormat(QImage::Format_ARGB32);
    SniPixmap p;
    p.width = img.width();
    p.height = img.height();
    p.bytes.resize(img.width() * img.height() * 4);
    auto *out = reinterpret_cast<uint32_t *>(p.bytes.data());
    for (int y = 0; y < img.height(); ++y) {
        const auto *line = reinterpret_cast<const uint32_t *>(img.constScanLine(y));
        for (int x = 0; x < img.width(); ++x)
            *out++ = qToBigEndian(line[x]);
    }
    return p;
}

QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuLayout &l)
{
    arg.beginStructure();
    arg << l.id << l.properties;
    arg.beginArray(qMetaTypeId<QDBusVariant>());
    for (const DBusMenuLayout &child : l.children)
        arg << QDBusVariant(QVariant::fromValue(child));
    arg.endArray();
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuLayout &l)
{
    arg.beginStructure();
    arg >> l.id >> l.properties;
    arg.beginArray();
    l.children.clear();
    while (!arg.atEnd()) {
        QDBusVariant v;
        arg >> v;
        l.children.append(qdbus_cast<DBusMenuLayout>(v.variant()));
    }
    arg.endArray();
    arg.endStructure();
    return arg;
}

QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuItemProperties &p)
{
    arg.beginStructure();
    arg << p.id << p.properties;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuItemProperties &p)
{
    arg.beginStructure();
    arg >> p.id >> p.properties;
    arg.endStructure();
    return arg;
}

QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuEvent &e)
{
    arg.beginStructure();
    arg << e.id << e.eventId << e.data << e.timestamp;
    arg.endStructure();
    return arg;
}

const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuEvent &e)
{
    arg.beginStructure();
    arg >> e.id >> e.eventId >> e.data >> e.timestamp;
    arg.endStructure();
    return arg;
}

// ===========================================================================
// DBusMenu: the tray's right-click menu
// ===========================================================================

DBusMenu::DBusMenu(QObject *parent)
    : QObject(parent)
{
    qDBusRegisterMetaType<DBusMenuLayout>();
    qDBusRegisterMetaType<DBusMenuItemProperties>();
    qDBusRegisterMetaType<DBusMenuItemPropertiesList>();
    qDBusRegisterMetaType<DBusMenuEvent>();
    qDBusRegisterMetaType<DBusMenuEventList>();
    new DBusMenuAdaptor(this);
}

void DBusMenu::setItems(const QList<Item> &items)
{
    m_items = items;
    ++m_revision;
    Q_EMIT LayoutUpdated(m_revision, 0);
}

QVariantMap DBusMenu::properties(int id) const
{
    if (id == 0)
        return {{QStringLiteral("children-display"), QStringLiteral("submenu")}};
    for (const Item &item : m_items) {
        if (item.id != id)
            continue;
        if (item.label.isEmpty())
            return {{QStringLiteral("type"), QStringLiteral("separator")}};
        QVariantMap p;
        // Underscores mark mnemonics in dbusmenu; a timer's name is literal.
        p.insert(QStringLiteral("label"), QString(item.label).replace(QLatin1Char('_'), QStringLiteral("__")));
        p.insert(QStringLiteral("enabled"), item.enabled);
        if (!item.iconName.isEmpty())
            p.insert(QStringLiteral("icon-name"), item.iconName);
        return p;
    }
    return {};
}

DBusMenuLayout DBusMenu::layout() const
{
    DBusMenuLayout root;
    root.properties = properties(0);
    for (const Item &item : m_items)
        root.children.append({item.id, properties(item.id), {}});
    return root;
}

DBusMenuAdaptor::DBusMenuAdaptor(DBusMenu *menu)
    : QDBusAbstractAdaptor(menu)
    , m_menu(menu)
{
    setAutoRelaySignals(true);
}

uint DBusMenuAdaptor::GetLayout(int parentId, int, const QStringList &, DBusMenuLayout &layout)
{
    if (parentId == 0)
        layout = m_menu->layout();
    else
        layout = {parentId, m_menu->properties(parentId), {}};
    return m_menu->revision();
}

DBusMenuItemPropertiesList DBusMenuAdaptor::GetGroupProperties(const QList<int> &ids, const QStringList &)
{
    DBusMenuItemPropertiesList list;
    for (int id : ids)
        list.append({id, m_menu->properties(id)});
    return list;
}

QDBusVariant DBusMenuAdaptor::GetProperty(int id, const QString &name)
{
    return QDBusVariant(m_menu->properties(id).value(name));
}

void DBusMenuAdaptor::Event(int id, const QString &eventId, const QDBusVariant &, uint)
{
    // Acted on a moment later, once the reply to this call has left: the
    // handler may quit or replace the process, which would swallow it.
    if (eventId == QLatin1String("clicked"))
        QTimer::singleShot(150, m_menu, [menu = m_menu, id] { Q_EMIT menu->triggered(id); });
}

QList<int> DBusMenuAdaptor::EventGroup(const DBusMenuEventList &events)
{
    for (const DBusMenuEvent &e : events)
        Event(e.id, e.eventId, e.data, e.timestamp);
    return {};
}

bool DBusMenuAdaptor::AboutToShow(int id)
{
    if (id != 0)
        return false;
    const uint before = m_menu->revision();
    Q_EMIT m_menu->aboutToShow(); // the owner refreshes the items now
    return m_menu->revision() != before;
}

QList<int> DBusMenuAdaptor::AboutToShowGroup(const QList<int> &ids, QList<int> &idErrors)
{
    idErrors.clear();
    QList<int> updates;
    for (int id : ids) {
        if (AboutToShow(id))
            updates.append(id);
    }
    return updates;
}

// ===========================================================================
// StatusNotifierItem
// ===========================================================================

StatusNotifierItem::StatusNotifierItem(QObject *parent)
    : QObject(parent)
{
    qDBusRegisterMetaType<SniPixmap>();
    qDBusRegisterMetaType<SniPixmapList>();
    qDBusRegisterMetaType<SniToolTip>();
    m_menu = new DBusMenu(this);

    const QImage logo(kLogo);
    if (!logo.isNull()) {
        for (int size : {22, 32, 48, 64})
            m_pixmaps.append(toSniPixmap(logo, size));
    }
    new SniAdaptor(this);
    m_service = QStringLiteral("org.kde.StatusNotifierItem-%1-1").arg(QCoreApplication::applicationPid());

    // Re-register whenever the tray host (plasmashell) restarts.
    m_watcher = new QDBusServiceWatcher(QStringLiteral("org.kde.StatusNotifierWatcher"),
                                        QDBusConnection::sessionBus(),
                                        QDBusServiceWatcher::WatchForRegistration, this);
    connect(m_watcher, &QDBusServiceWatcher::serviceRegistered, this, [this] {
        if (m_visible)
            registerWithWatcher();
    });
}

StatusNotifierItem::~StatusNotifierItem()
{
    setVisible(false);
}

void StatusNotifierItem::setVisible(bool visible)
{
    if (visible == m_visible)
        return;
    m_visible = visible;
    auto bus = QDBusConnection::sessionBus();
    if (visible) {
        bus.registerObject(QStringLiteral("/StatusNotifierItem"), this, QDBusConnection::ExportAdaptors);
        bus.registerObject(QStringLiteral("/MenuBar"), m_menu, QDBusConnection::ExportAdaptors);
        bus.registerService(m_service);
        registerWithWatcher();
    } else {
        bus.unregisterService(m_service);
        bus.unregisterObject(QStringLiteral("/MenuBar"));
        bus.unregisterObject(QStringLiteral("/StatusNotifierItem"));
    }
}

void StatusNotifierItem::registerWithWatcher()
{
    auto msg = QDBusMessage::createMethodCall(QStringLiteral("org.kde.StatusNotifierWatcher"),
                                              QStringLiteral("/StatusNotifierWatcher"),
                                              QStringLiteral("org.kde.StatusNotifierWatcher"),
                                              QStringLiteral("RegisterStatusNotifierItem"));
    msg << m_service;
    QDBusConnection::sessionBus().asyncCall(msg);
}

void StatusNotifierItem::setToolTip(const QString &text)
{
    if (text == m_toolTip)
        return;
    m_toolTip = text;
    if (m_visible)
        Q_EMIT NewToolTip();
}

SniToolTip StatusNotifierItem::toolTip() const
{
    SniToolTip t;
    t.title = QStringLiteral("Vaemur");
    t.text = m_toolTip;
    return t;
}

SniAdaptor::SniAdaptor(StatusNotifierItem *item)
    : QDBusAbstractAdaptor(item)
    , m_item(item)
{
    setAutoRelaySignals(true);
}

void SniAdaptor::Activate(int, int)
{
    Q_EMIT m_item->activated();
}

void SniAdaptor::SecondaryActivate(int, int)
{
    Q_EMIT m_item->activated();
}

void SniAdaptor::ContextMenu(int, int)
{
    Q_EMIT m_item->activated();
}

void SniAdaptor::Scroll(int, const QString &)
{
}

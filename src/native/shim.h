// Desktop integration for Vaemur: everything that talks to the session
// over D-Bus or to the kernel. It all runs on the Qt main loop: no extra
// threads, no async runtime.
//
// Two front ends share it:
//  - Native: the QML singleton used while the window exists.
//  - Background: a tiny controller with no QML engine at all. A hidden
//    window with running timers re-execs into it, so waiting for a timer
//    costs a few MiB instead of a whole Qt Quick scene.
#pragma once

#include <QtCore/QHash>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QStringList>
#include <QtCore/QTimer>
#include <QtQml/qqmlregistration.h>

class QProcess;
class QSocketNotifier;
class StatusNotifierItem;

class Integration : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "io.github.budsft.vaemur")

public:
    explicit Integration(QObject *parent = nullptr);
    ~Integration() override;

    /// Wakes `due()` at a wall-clock time (ms since the epoch). It also
    /// fires right after resume from suspend or a clock change, so a timer
    /// never finishes late. 0 or less disarms.
    Q_INVOKABLE void armDue(double epochMs);
    /// Shows a desktop notification. With a timer id of 0 or more it also
    /// has "+1 min" and "+5 min" buttons (snoozeRequested) and "Dismiss"
    /// (dismissRequested), and it stays up until it is answered or closed,
    /// or its timer leaves `finishedTimers`.
    Q_INVOKABLE void notify(const QString &summary, const QString &body, int timerId = -1);
    /// Plays a chime twice (a repeating timer's round). Chimes run in
    /// PipeWire's or PulseAudio's player, out of process, so no audio stack
    /// is ever loaded into Vaemur.
    Q_INVOKABLE void playChime(const QString &chime);
    /// Plays a chime once, cutting off the previous preview (pickers).
    Q_INVOKABLE void previewChime(const QString &chime);

    /// While ringing, `chime` repeats until ringing is turned off (every
    /// finished timer dismissed).
    bool ringing() const { return m_ringing; }
    void setRinging(bool ringing);
    QString chime() const { return m_chime; }
    void setChime(const QString &chime);

    /// Ids of the finished timers not yet dealt with, comma-separated. A
    /// notification closes once its timer is no longer among them
    /// (dismissed, snoozed, reset or deleted in the window).
    QString finishedTimers() const { return m_finishedTimers; }
    void setFinishedTimers(const QString &ids);
    /// A finished timer's notification is up: its buttons need this process.
    bool alertsOpen() const { return m_alertsOpen; }

    bool trayVisible() const;
    void setTrayVisible(bool visible);
    QString trayToolTip() const { return m_trayToolTip; }
    void setTrayToolTip(const QString &text);

    /// The timers the tray menu lists ("label\tendMs\tstep" lines, endMs 0
    /// for a finished one, step for a routine). Set when trayMenuAboutToShow asks for them.
    Q_INVOKABLE void setTrayTimers(const QString &lines) { m_trayTimers = lines; }

    /// Replaces this process with Vaemur started with `args`.
    void execSelf(const QStringList &args);

public Q_SLOTS:
    Q_SCRIPTABLE void Activate(const QString &activationToken);

Q_SIGNALS:
    void due();
    void activateRequested();
    void dismissRequested(int timerId);
    void snoozeRequested(int timerId, int ms);
    void ringingChanged();
    void chimeChanged();
    void finishedTimersChanged();
    void alertsOpenChanged();
    void trayActivated();
    /// The tray menu is opening: call setTrayTimers with the current list.
    void trayMenuAboutToShow();
    /// Quit for real, from the tray menu.
    void quitRequested();
    void trayVisibleChanged();
    void trayToolTipChanged();

private Q_SLOTS:
    void onNotificationAction(uint id, const QString &action);
    void onActivationToken(uint id, const QString &token);
    void onNotificationClosed(uint id, uint reason);

private:
    void playChimeOnce();
    void stopChime();
    bool isFinished(int timerId) const;
    void updateAlertsOpen();
    void rebuildTrayMenu();
    void onTrayMenuTriggered(int id);

    int m_timerFd = -1;
    QSocketNotifier *m_dueNotifier = nullptr;
    StatusNotifierItem *m_tray = nullptr;
    QString m_trayToolTip;
    QString m_trayTimers;
    /// Our notifications: id -> the timer its Dismiss button acts on (-1
    /// for none).
    QHash<uint, int> m_notifications;
    QString m_finishedTimers;
    bool m_alertsOpen = false;
    QPointer<QProcess> m_chimeProc;
    QPointer<QProcess> m_previewProc;
    QString m_chime;
    QString m_oneShotChime;
    QTimer m_chimeGap;
    int m_chimesLeft = 0;
    bool m_ringing = false;
};

class Native : public Integration
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString startView READ startView CONSTANT)
    /// Development only: VAEMUR_CAPTURE="dir|cmd;cmd;..." scripts the UI and
    /// saves frames (see qml/DevCapture.qml). Empty in normal use.
    Q_PROPERTY(QString devCapture READ devCapture CONSTANT)
    Q_PROPERTY(bool trayVisible READ trayVisible WRITE setTrayVisible NOTIFY trayVisibleChanged)
    Q_PROPERTY(QString trayToolTip READ trayToolTip WRITE setTrayToolTip NOTIFY trayToolTipChanged)
    Q_PROPERTY(bool ringing READ ringing WRITE setRinging NOTIFY ringingChanged)
    Q_PROPERTY(QString chime READ chime WRITE setChime NOTIFY chimeChanged)
    Q_PROPERTY(QString finishedTimers READ finishedTimers WRITE setFinishedTimers NOTIFY finishedTimersChanged)
    Q_PROPERTY(bool alertsOpen READ alertsOpen NOTIFY alertsOpenChanged)

public:
    explicit Native(QObject *parent = nullptr);

    QString startView() const;
    QString devCapture() const;

    /// Applies taskbar and keep-above state to our window through KWin.
    Q_INVOKABLE void applyWindowState(bool skipTaskbar, bool keepAbove);
    /// Lets the window drop its graphics context and scene graph when hidden.
    Q_INVOKABLE void configureWindow(QObject *window);
    /// Gives caches and freed heap back to the system (after hiding).
    Q_INVOKABLE void releaseMemory(QObject *window);
    /// Development only (VAEMUR_CAPTURE): sends a mouse event to the window.
    /// kind: 0 press, 1 move, 2 release; button: 1 left, 2 right.
    Q_INVOKABLE void devPointer(QObject *window, int kind, qreal x, qreal y, int button);
    /// Development only (VAEMUR_CAPTURE): scrolls the wheel at a point.
    Q_INVOKABLE void devWheel(QObject *window, qreal x, qreal y, int deltaY);
    /// Hands running timers over to the lightweight background process.
    Q_INVOKABLE void enterBackground();
    /// Starts Vaemur afresh in this process, so that settings Qt reads only
    /// at startup (the interface size) apply. Timers carry on.
    Q_INVOKABLE void restart();
};

class Background : public Integration
{
    Q_OBJECT
public:
    explicit Background(QObject *parent = nullptr);

private:
    void processDue();
    void update(bool justFinished);
    void openWindow();

    QTimer m_idleQuit;
};

/// Called from Rust before the QML engine exists (which then creates the
/// one Native instance itself). Returns false when another Vaemur is
/// already running: it has been asked to show itself and this process
/// should exit.
bool vaemurNativeInit(const QString &startView);

/// Runs background mode on an existing QCoreApplication; returns the exit
/// code.
int vaemurRunBackground();

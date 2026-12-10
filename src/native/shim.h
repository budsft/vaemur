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

#include <QtCore/QObject>
#include <QtCore/QSet>
#include <QtCore/QString>
#include <QtCore/QStringList>
#include <QtCore/QTimer>
#include <QtQml/qqmlregistration.h>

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
    Q_INVOKABLE void notify(const QString &summary, const QString &body);
    /// Plays the chime with PipeWire's or PulseAudio's player, out of
    /// process, so no audio stack is ever loaded into Vaemur.
    Q_INVOKABLE void playChime();

    bool trayVisible() const;
    void setTrayVisible(bool visible);
    QString trayToolTip() const { return m_trayToolTip; }
    void setTrayToolTip(const QString &text);

    /// Replaces this process with Vaemur started with `args`.
    void execSelf(const QStringList &args);

public Q_SLOTS:
    Q_SCRIPTABLE void Activate(const QString &activationToken);

Q_SIGNALS:
    void due();
    void activateRequested();
    void trayActivated();
    void trayVisibleChanged();
    void trayToolTipChanged();

private Q_SLOTS:
    void onNotificationAction(uint id, const QString &action);
    void onActivationToken(uint id, const QString &token);

private:
    void playChimeOnce();

    int m_timerFd = -1;
    QSocketNotifier *m_dueNotifier = nullptr;
    StatusNotifierItem *m_tray = nullptr;
    QString m_trayToolTip;
    QSet<uint> m_notificationIds;
    int m_chimesLeft = 0;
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
    /// Hands running timers over to the lightweight background process.
    Q_INVOKABLE void enterBackground();
};

class Background : public Integration
{
    Q_OBJECT
public:
    explicit Background(QObject *parent = nullptr);

private:
    void processDue();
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

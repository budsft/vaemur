// A minimal StatusNotifierItem (the protocol Plasma's system tray speaks),
// written against QtDBus so Vaemur needs neither QtWidgets nor KF6 for it.
#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtDBus/QDBusAbstractAdaptor>
#include <QtDBus/QDBusArgument>
#include <QtDBus/QDBusObjectPath>

struct SniPixmap
{
    int width = 0;
    int height = 0;
    QByteArray bytes; // ARGB32, network byte order
};
using SniPixmapList = QList<SniPixmap>;

struct SniToolTip
{
    QString iconName;
    SniPixmapList image;
    QString title;
    QString text;
};

Q_DECLARE_METATYPE(SniPixmap)
Q_DECLARE_METATYPE(SniToolTip)

QDBusArgument &operator<<(QDBusArgument &arg, const SniPixmap &p);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniPixmap &p);
QDBusArgument &operator<<(QDBusArgument &arg, const SniToolTip &t);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniToolTip &t);

class QDBusServiceWatcher;

class StatusNotifierItem : public QObject
{
    Q_OBJECT
public:
    explicit StatusNotifierItem(QObject *parent = nullptr);
    ~StatusNotifierItem() override;

    bool isVisible() const { return m_visible; }
    void setVisible(bool visible);
    void setToolTip(const QString &text);

    // Read by the adaptor.
    SniPixmapList pixmaps() const { return m_pixmaps; }
    SniToolTip toolTip() const;

Q_SIGNALS:
    void activated();
    void NewToolTip();

private:
    void registerWithWatcher();

    bool m_visible = false;
    QString m_service;
    QString m_toolTip;
    SniPixmapList m_pixmaps;
    QDBusServiceWatcher *m_watcher = nullptr;
};

class SniAdaptor : public QDBusAbstractAdaptor
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.StatusNotifierItem")
    Q_PROPERTY(QString Category READ category)
    Q_PROPERTY(QString Id READ id)
    Q_PROPERTY(QString Title READ title)
    Q_PROPERTY(QString Status READ status)
    Q_PROPERTY(int WindowId READ windowId)
    Q_PROPERTY(QString IconName READ iconName)
    Q_PROPERTY(SniPixmapList IconPixmap READ iconPixmap)
    Q_PROPERTY(QString OverlayIconName READ empty)
    Q_PROPERTY(SniPixmapList OverlayIconPixmap READ noPixmaps)
    Q_PROPERTY(QString AttentionIconName READ empty)
    Q_PROPERTY(SniPixmapList AttentionIconPixmap READ noPixmaps)
    Q_PROPERTY(QString AttentionMovieName READ empty)
    Q_PROPERTY(SniToolTip ToolTip READ toolTip)
    Q_PROPERTY(QString IconThemePath READ empty)
    Q_PROPERTY(bool ItemIsMenu READ itemIsMenu)
    Q_PROPERTY(QDBusObjectPath Menu READ menu)

public:
    explicit SniAdaptor(StatusNotifierItem *item);

    QString category() const { return QStringLiteral("ApplicationStatus"); }
    QString id() const { return QStringLiteral("vaemur"); }
    QString title() const { return QStringLiteral("Vaemur"); }
    QString status() const { return QStringLiteral("Active"); }
    int windowId() const { return 0; }
    QString iconName() const { return QString(); }
    SniPixmapList iconPixmap() const { return m_item->pixmaps(); }
    QString empty() const { return QString(); }
    SniPixmapList noPixmaps() const { return {}; }
    SniToolTip toolTip() const { return m_item->toolTip(); }
    bool itemIsMenu() const { return false; }
    QDBusObjectPath menu() const { return QDBusObjectPath(QStringLiteral("/NO_DBUSMENU")); }

public Q_SLOTS:
    void Activate(int x, int y);
    void SecondaryActivate(int x, int y);
    void ContextMenu(int x, int y);
    void Scroll(int delta, const QString &orientation);

Q_SIGNALS:
    void NewTitle();
    void NewIcon();
    void NewToolTip();
    void NewStatus(const QString &status);

private:
    StatusNotifierItem *m_item;
};

// A minimal StatusNotifierItem (the protocol Plasma's system tray speaks)
// and its right-click menu (com.canonical.dbusmenu, which the tray draws
// itself), written against QtDBus so Vaemur needs neither QtWidgets nor
// KF6 for them.
#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtDBus/QDBusAbstractAdaptor>
#include <QtDBus/QDBusArgument>
#include <QtDBus/QDBusObjectPath>
#include <QtDBus/QDBusVariant>
#include <QtCore/QVariantMap>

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

/// A menu item and its children, as dbusmenu's GetLayout sends it:
/// (ia{sv}av), each child wrapped in a variant.
struct DBusMenuLayout
{
    int id = 0;
    QVariantMap properties;
    QList<DBusMenuLayout> children;
};

/// One item's properties, for GetGroupProperties: (ia{sv}).
struct DBusMenuItemProperties
{
    int id = 0;
    QVariantMap properties;
};
using DBusMenuItemPropertiesList = QList<DBusMenuItemProperties>;

/// One event of an EventGroup call: (isvu).
struct DBusMenuEvent
{
    int id = 0;
    QString eventId;
    QDBusVariant data;
    uint timestamp = 0;
};
using DBusMenuEventList = QList<DBusMenuEvent>;

Q_DECLARE_METATYPE(SniPixmap)
Q_DECLARE_METATYPE(SniToolTip)
Q_DECLARE_METATYPE(DBusMenuLayout)
Q_DECLARE_METATYPE(DBusMenuItemProperties)
Q_DECLARE_METATYPE(DBusMenuEvent)

QDBusArgument &operator<<(QDBusArgument &arg, const SniPixmap &p);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniPixmap &p);
QDBusArgument &operator<<(QDBusArgument &arg, const SniToolTip &t);
const QDBusArgument &operator>>(const QDBusArgument &arg, SniToolTip &t);
QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuLayout &l);
const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuLayout &l);
QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuItemProperties &p);
const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuItemProperties &p);
QDBusArgument &operator<<(QDBusArgument &arg, const DBusMenuEvent &e);
const QDBusArgument &operator>>(const QDBusArgument &arg, DBusMenuEvent &e);

/// The tray's right-click menu: a flat list of items. The tray host asks
/// for it as the menu opens (aboutToShow), so the owner can refresh it
/// right then.
class DBusMenu : public QObject
{
    Q_OBJECT
public:
    struct Item
    {
        int id = 0;
        QString label;    // empty: a separator
        QString iconName;
        bool enabled = true;
    };

    explicit DBusMenu(QObject *parent = nullptr);

    void setItems(const QList<Item> &items);
    uint revision() const { return m_revision; }
    DBusMenuLayout layout() const;
    QVariantMap properties(int id) const;

Q_SIGNALS:
    /// The tray host is about to show the menu.
    void aboutToShow();
    void triggered(int id);
    /// For the adaptor: the layout changed.
    void LayoutUpdated(uint revision, int parent);

private:
    QList<Item> m_items;
    uint m_revision = 1;
};

class DBusMenuAdaptor : public QDBusAbstractAdaptor
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "com.canonical.dbusmenu")
    Q_PROPERTY(uint Version READ version)
    Q_PROPERTY(QString TextDirection READ textDirection)
    Q_PROPERTY(QString Status READ status)
    Q_PROPERTY(QStringList IconThemePath READ iconThemePath)

public:
    explicit DBusMenuAdaptor(DBusMenu *menu);

    uint version() const { return 3; }
    QString textDirection() const { return QStringLiteral("ltr"); }
    QString status() const { return QStringLiteral("normal"); }
    QStringList iconThemePath() const { return {}; }

public Q_SLOTS:
    uint GetLayout(int parentId, int recursionDepth, const QStringList &propertyNames, DBusMenuLayout &layout);
    DBusMenuItemPropertiesList GetGroupProperties(const QList<int> &ids, const QStringList &propertyNames);
    QDBusVariant GetProperty(int id, const QString &name);
    void Event(int id, const QString &eventId, const QDBusVariant &data, uint timestamp);
    QList<int> EventGroup(const DBusMenuEventList &events);
    bool AboutToShow(int id);
    QList<int> AboutToShowGroup(const QList<int> &ids, QList<int> &idErrors);

Q_SIGNALS:
    void LayoutUpdated(uint revision, int parent);

private:
    DBusMenu *m_menu;
};

class QDBusServiceWatcher;

class StatusNotifierItem : public QObject
{
    Q_OBJECT
public:
    explicit StatusNotifierItem(QObject *parent = nullptr);
    ~StatusNotifierItem() override;

    bool isVisible() const { return m_visible; }
    DBusMenu *menu() const { return m_menu; }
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
    DBusMenu *m_menu = nullptr;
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
    QDBusObjectPath menu() const { return QDBusObjectPath(QStringLiteral("/MenuBar")); }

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

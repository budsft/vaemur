import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Groups as a sidebar on the left: rows with icon, name and a status
// badge, or an icon-only rail when `collapsed`. The view and settings
// buttons sit at the bottom.
Item {
    id: rail

    property bool collapsed: false
    property real cornerRadius: 18

    implicitWidth: collapsed ? 60 : 196
    Behavior on implicitWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    // Tinted panel; only its left corners follow the window's rounding (the
    // right ones are clipped off, so the translucent fill never overlaps).
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            width: parent.width + rail.cornerRadius
            height: parent.height
            radius: rail.cornerRadius
            color: Qt.alpha(Kirigami.Theme.textColor, 0.035)
        }
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
    }

    // -- header ------------------------------------------------------------
    Row {
        id: header
        x: rail.collapsed ? (rail.width - logo.width) / 2 : 16
        y: 20
        spacing: 9
        Image {
            id: logo
            source: Util.logo
            sourceSize.width: 28
            sourceSize.height: 28
            width: 26
            height: 26
            fillMode: Image.PreserveAspectFit
        }
        Text {
            visible: !rail.collapsed
            anchors.verticalCenter: parent.verticalCenter
            text: "Vaemur"
            color: Kirigami.Theme.textColor
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
    }

    Text {
        id: sectionLabel
        x: 18
        anchors.top: header.bottom
        anchors.topMargin: 18
        visible: !rail.collapsed
        height: visible ? implicitHeight : 0
        text: "GROUPS"
        color: Kirigami.Theme.disabledTextColor
        font.pixelSize: 10
        font.weight: Font.DemiBold
        font.letterSpacing: 1.2
    }

    // -- group rows ----------------------------------------------------------
    ListView {
        id: list
        anchors.top: sectionLabel.bottom
        anchors.topMargin: rail.collapsed ? 16 : 6
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        anchors.bottomMargin: 6
        leftMargin: 8
        rightMargin: 8
        spacing: 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Ui.groups.length
        currentIndex: App.currentGroup

        delegate: Rectangle {
            id: row
            required property int index
            readonly property var g: Ui.groups[index] || Ui.fallbackGroup
            readonly property bool active: index === App.currentGroup
            width: list.width - list.leftMargin - list.rightMargin
            height: 40
            radius: 11
            color: active ? Qt.alpha(g.accent, 0.16)
                 : (rowHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : "transparent")
            Behavior on color { ColorAnimation { duration: 140 } }

            // accent marker on the active row
            Rectangle {
                visible: row.active && !rail.collapsed
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 18
                radius: 1.5
                color: row.g.accent
            }

            Kirigami.Icon {
                id: rowIcon
                x: rail.collapsed ? (parent.width - width) / 2 : 12
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                source: Util.iconSource(row.g.icon)
                isMask: true
                color: row.g.accent
            }

            Text {
                visible: !rail.collapsed
                anchors.left: rowIcon.right
                anchors.leftMargin: 10
                anchors.right: badge.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: row.g.name
                elide: Text.ElideRight
                color: Kirigami.Theme.textColor
                font.pixelSize: 13
                font.weight: row.active ? Font.DemiBold : Font.Normal
            }

            // Running count (accent pill), finished (red), or timer count.
            Rectangle {
                id: badge
                readonly property bool alert: row.g.finished > 0
                readonly property bool busy: row.g.running > 0
                visible: !rail.collapsed && row.g.count > 0
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(20, badgeText.implicitWidth + 12)
                height: 20
                radius: 10
                color: alert ? "#ef4444" : (busy ? row.g.accent : "transparent")
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: badge.alert ? row.g.finished : (badge.busy ? row.g.running : row.g.count)
                    color: badge.alert ? "white" : badge.busy ? Util.ink(row.g.accent) : Kirigami.Theme.disabledTextColor
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }

            // Collapsed: a dot in the corner instead of the badge.
            Rectangle {
                visible: rail.collapsed && (row.g.running > 0 || row.g.finished > 0)
                width: 8
                height: 8
                radius: 4
                x: parent.width / 2 + 7
                y: 6
                color: row.g.finished > 0 ? "#ef4444" : row.g.accent
                border.width: 1.5
                border.color: Kirigami.Theme.backgroundColor
            }

            GroupDropTarget {
                groupIndex: row.index
                radius: row.radius
                accent: row.g.accent
            }

            HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onTapped: (point, button) => {
                    if (button === Qt.RightButton)
                        Ui.popupGroupMenu(row.index, row)
                    else
                        App.currentGroup = row.index
                }
                onDoubleTapped: Ui.editGroup(row.index)
            }
            QQC2.ToolTip.visible: rail.collapsed && rowHover.hovered
            QQC2.ToolTip.text: row.g.name + (row.g.running > 0 ? " · " + row.g.running + " running" : "")
            QQC2.ToolTip.delay: 300
            Accessible.role: Accessible.PageTab
            Accessible.name: row.g.name
        }

        footer: Item {
            width: list.width - list.leftMargin - list.rightMargin
            height: 44
            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 4
                radius: 11
                color: addHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : "transparent"
                Kirigami.Icon {
                    id: addIcon
                    x: rail.collapsed ? (parent.width - width) / 2 : 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    source: "list-add"
                    isMask: true
                    color: Kirigami.Theme.disabledTextColor
                }
                Text {
                    visible: !rail.collapsed
                    anchors.left: addIcon.right
                    anchors.leftMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    text: "New group"
                    color: Kirigami.Theme.disabledTextColor
                    font.pixelSize: 13
                }
                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Ui.newGroup() }
                QQC2.ToolTip.visible: rail.collapsed && addHover.hovered
                QQC2.ToolTip.text: "New group"
            }
        }
    }

    // -- footer: view + settings ---------------------------------------------
    Item {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: rail.collapsed ? 84 : 52

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            height: 1
            color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
        }

        Grid {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 2
            columns: rail.collapsed ? 1 : 2
            spacing: rail.collapsed ? 4 : 8

            IconButton {
                id: viewButton
                size: 32
                icon: Ui.view === "compact" ? "view-list-details" : "view-grid"
                tip: "View"
                onClicked: Ui.popupViewMenu(viewButton)
            }
            IconButton {
                size: 32
                icon: "configure"
                tip: "Settings"
                onClicked: Ui.openSettings()
            }
        }
    }
}

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Group chips plus the view and settings buttons.
Item {
    id: bar

    property bool compact: false
    implicitHeight: 40

    function groupMenu(index, parentItem) {
        Ui.popupGroupMenu(index, parentItem)
    }

    Flickable {
        id: flick
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: tools.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        height: 34
        contentWidth: chips.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        WheelHandler {
            onWheel: event => {
                flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width,
                    flick.contentX - (event.angleDelta.y || event.angleDelta.x) / 2))
            }
        }

        Row {
            id: chips
            spacing: 4
            height: parent.height

            Repeater {
                model: Ui.groups.length
                delegate: Rectangle {
                    id: chip
                    required property int index
                    readonly property var g: Ui.groups[index] || Ui.fallbackGroup
                    readonly property bool active: index === App.currentGroup
                    readonly property bool iconOnly: bar.compact && !active
                    height: 34
                    width: content.implicitWidth + (iconOnly ? 18 : 24)
                    radius: height / 2
                    color: active ? g.accent : (chipHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent")
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Row {
                        id: content
                        anchors.centerIn: parent
                        spacing: 6
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            source: Util.iconSource(chip.g.icon)
                            isMask: true
                            color: chip.active ? Util.ink(chip.g.accent) : chip.g.accent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !chip.iconOnly
                            text: chip.g.name
                            color: chip.active ? Util.ink(chip.g.accent) : Kirigami.Theme.textColor
                            font.pixelSize: 13
                            font.weight: chip.active ? Font.DemiBold : Font.Normal
                        }
                    }

                    // running / finished badge
                    Rectangle {
                        visible: chip.g.running > 0 || chip.g.finished > 0
                        width: 7
                        height: 7
                        radius: 3.5
                        x: parent.width - 10
                        y: 4
                        color: chip.g.finished > 0 ? "#ef4444" : (chip.active ? Util.ink(chip.g.accent) : chip.g.accent)
                        border.width: 1.5
                        border.color: Kirigami.Theme.backgroundColor
                    }

                    GroupDropTarget {
                        groupIndex: chip.index
                        radius: chip.radius
                        accent: chip.g.accent
                    }

                    HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onTapped: (point, button) => {
                            if (button === Qt.RightButton)
                                bar.groupMenu(chip.index, chip)
                            else
                                App.currentGroup = chip.index
                        }
                        onDoubleTapped: Ui.editGroup(chip.index)
                    }
                    QQC2.ToolTip.visible: chipHover.hovered && chip.iconOnly
                    QQC2.ToolTip.text: chip.g.name
                    QQC2.ToolTip.delay: 500
                    Accessible.role: Accessible.PageTab
                    Accessible.name: chip.g.name
                }
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 30
                icon: "list-add"
                tip: "New group"
                onClicked: Ui.newGroup()
            }
        }
    }

    Row {
        id: tools
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        IconButton {
            id: viewButton
            size: 30
            icon: Ui.view === "compact" ? "view-list-details" : "view-grid"
            tip: "View"
            onClicked: Ui.popupViewMenu(viewButton)
        }
        IconButton {
            size: 30
            icon: "configure"
            tip: "Settings"
            onClicked: Ui.openSettings()
        }
    }
}

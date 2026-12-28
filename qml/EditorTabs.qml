import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A row of pill tabs for the template editor (Timer · Look · When done). Each tab
// is {name, icon}; `current` is the chosen one.
Row {
    id: tabs

    property var model: []
    property int current: 0
    property color accent: Ui.accent

    spacing: 4

    Repeater {
        model: tabs.model
        delegate: Rectangle {
            id: tab
            required property var modelData
            required property int index
            readonly property bool chosen: tabs.current === index
            width: content.implicitWidth + 26
            height: 34
            radius: height / 2
            color: chosen ? Qt.alpha(tabs.accent, 0.18)
                 : (hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : "transparent")
            border.width: chosen ? 1 : 0
            border.color: Qt.alpha(tabs.accent, 0.45)
            Behavior on color { ColorAnimation { duration: 120 } }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: 7
                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    source: tab.modelData.icon
                    color: tab.chosen ? tabs.accent : Kirigami.Theme.textColor
                    isMask: tab.chosen
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.modelData.name
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 13
                    font.weight: tab.chosen ? Font.DemiBold : Font.Normal
                }
            }

            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: tabs.current = tab.index }
            Accessible.role: Accessible.PageTab
            Accessible.name: tab.modelData.name
        }
    }
}

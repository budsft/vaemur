import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// One choice in a list: its name, a dot when it's the chosen one, and a
// note at the right.
Rectangle {
    id: entry

    property string text
    property string note
    property bool chosen: false
    /// Where the arrow keys are.
    property bool current: false
    property color accent: Ui.accent
    signal clicked()

    implicitHeight: 32
    radius: 9
    color: hover.hovered || current ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent"

    Text {
        id: name
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width - 34 - noteText.implicitWidth)
        elide: Text.ElideRight
        text: entry.text
        color: Kirigami.Theme.textColor
        font.pixelSize: 13
        font.weight: entry.chosen ? Font.DemiBold : Font.Normal
    }
    Rectangle {
        visible: entry.chosen
        anchors.left: name.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        radius: 3
        color: entry.accent
    }
    Text {
        id: noteText
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: entry.note
        color: Kirigami.Theme.textColor
        opacity: 0.55
        font.pixelSize: 11
        font.features: { "tnum": 1 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: entry.clicked() }
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checked: chosen
}

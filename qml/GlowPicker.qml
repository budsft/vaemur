import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Swatches for the close button's light: each is the lit window corner in
// miniature.
Flow {
    id: gp
    property string value: "amber"
    /// Draw the × in them, as the button does.
    property bool mark: false
    signal picked(string key)
    spacing: 6

    Repeater {
        model: Util.closeGlows
        delegate: QQC2.AbstractButton {
            id: swatch
            required property var modelData
            readonly property bool current: gp.value === modelData.key
            implicitWidth: 62
            implicitHeight: 42
            text: modelData.name
            Accessible.role: Accessible.RadioButton
            Accessible.checked: current
            onClicked: gp.picked(modelData.key)
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: text
            HoverHandler { cursorShape: Qt.PointingHandCursor }

            background: Rectangle {
                radius: 8
                color: Kirigami.Theme.backgroundColor
            }
            contentItem: Item {
                CloseGlow {
                    anchors.fill: parent
                    tone: swatch.modelData.key
                    mark: gp.mark ? 1 : 0
                    heat: 1
                    flare: swatch.down ? 1 : 0
                    area: Qt.size(118, 80)
                    corner: 8 * area.width / width
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: "transparent"
                    border.width: swatch.current || swatch.visualFocus ? 2 : 1
                    border.color: swatch.current || swatch.visualFocus ? Kirigami.Theme.highlightColor
                                                                       : Qt.alpha(Kirigami.Theme.textColor, 0.2)
                }
            }
        }
    }
}

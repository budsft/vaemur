import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A small rounded one-tap choice.
Rectangle {
    id: chip
    property string label
    property bool selected: false
    property string tip
    signal tapped()
    width: chipText.implicitWidth + 20
    height: 28
    radius: 14
    color: selected ? Ui.accent : (chipHover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.1) : Qt.alpha(Kirigami.Theme.textColor, 0.05))
    Text {
        id: chipText
        anchors.centerIn: parent
        text: chip.label
        color: chip.selected ? Util.ink(Ui.accent) : Kirigami.Theme.textColor
        font.pixelSize: 12
    }
    HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: chip.tapped() }
    QQC2.ToolTip.visible: tip.length > 0 && chipHover.hovered
    QQC2.ToolTip.delay: 500
    QQC2.ToolTip.text: tip
}

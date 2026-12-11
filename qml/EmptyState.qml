import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

Column {
    spacing: 10
    property real iconSize: 64

    Kirigami.Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.iconSize
        height: width
        source: Util.iconSource(Ui.group.icon)
        isMask: true
        color: Qt.alpha(Ui.accent, 0.55)
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "No timers in " + Ui.group.name
        color: Kirigami.Theme.textColor
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Press + to add a timer, or N for a " + Util.formatDuration(Ui.group.template.duration_ms) + " one"
        color: Kirigami.Theme.disabledTextColor
        font.pixelSize: 12
    }
}

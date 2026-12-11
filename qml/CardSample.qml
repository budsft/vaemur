import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A tiny timer card wearing a look, for galleries and pickers.
Rectangle {
    id: sample

    property string look: "plain"
    property bool live: false
    property bool showDial: true
    property color accent: Ui.accent
    readonly property bool dark: Util.cardIsDark(look)

    radius: Math.min(width, height) * 0.16
    color: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.04))
    Kirigami.Theme.inherit: !dark
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    Loader {
        anchors.fill: parent
        active: sample.look !== "plain"
        sourceComponent: CardFx {
            look: sample.look
            color: sample.accent
            radius: sample.radius
            level: 0.62
            live: sample.live && Ui.motion > 0
        }
    }
    Dial {
        visible: sample.showDial
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.04
        width: Math.min(parent.width, parent.height) * 0.56
        height: width
        thickness: Math.max(2.5, width * 0.07)
        showText: false
        fraction: 0.62
        accent: sample.accent
    }
    Rectangle {
        anchors.fill: parent
        radius: sample.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }
}

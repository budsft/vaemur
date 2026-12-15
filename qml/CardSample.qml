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
    property color ringColor: accent
    /// The light its ring casts.
    property string light: "off"
    property color lookColor: accent
    /// Shows a start button too, in this color (transparent: none).
    property color buttonColor: "transparent"
    readonly property bool dark: Util.cardIsDark(look)
    // No color is a light gray on a dark look, as on a real card.
    readonly property color shownRing: dark && Qt.colorEqual(ringColor, Ui.neutral) ? Ui.neutralOnDark : ringColor
    readonly property color shownButton: dark && Qt.colorEqual(buttonColor, Ui.neutral) ? Ui.neutralOnDark : buttonColor

    radius: Math.min(width, height) * 0.16
    color: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.04))
    Kirigami.Theme.inherit: !dark
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    Loader {
        anchors.fill: parent
        active: sample.look !== "plain"
        sourceComponent: CardFx {
            look: sample.look
            color: sample.lookColor
            radius: sample.radius
            level: 0.62
            live: sample.live && Ui.motion > 0
        }
    }
    RingLight {
        anchors.fill: parent
        dial: dial
        level: sample.light
        radius: sample.radius
    }
    Dial {
        id: dial
        lit: sample.light !== "off"
        running: lit
        visible: sample.showDial
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * (sample.buttonColor.a > 0 ? 0.1 : 0.04)
        width: Math.min(parent.width, parent.height) * 0.56
        height: width
        thickness: Math.max(2.5, width * 0.07)
        showText: false
        fraction: 0.62
        accent: sample.shownRing
    }
    Rectangle {
        visible: sample.buttonColor.a > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.07
        width: parent.width * 0.2
        height: width
        radius: width / 2
        color: sample.shownButton
        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.6
            height: width
            isMask: true
            color: Util.ink(sample.shownButton)
            source: "media-playback-start"
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: sample.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// A dropdown of start animations with a live preview dial.
RowLayout {
    id: ap

    property string value: "inherit"
    property bool allowInherit: true
    /// The color the preview is drawn in.
    property color accent: Ui.accent
    /// What "Default" resolves to, shown in its label and used by the preview.
    property string inheritsFrom: Ui.settings.animation
    readonly property var options: (allowInherit
        ? [{ key: "inherit", name: "Default (" + Util.animationName(inheritsFrom) + ")" }]
        : []).concat([{ key: "random", name: "Random" }, { key: "none", name: "None" }], Util.animations)
    spacing: 10

    function preview() {
        let k = ap.value === "inherit" ? ap.inheritsFrom : ap.value
        if (k === "random" || k === "inherit")
            k = Util.animations[Math.floor(Math.random() * Util.animations.length)].key
        if (k !== "none")
            dial.startAnimation.play(k)
    }

    QQC2.ComboBox {
        id: combo
        Layout.fillWidth: true
        model: ap.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(ap.value))
        onActivated: {
            ap.value = currentValue
            ap.preview()
        }
    }

    Dial {
        accent: ap.accent
        id: dial
        Layout.preferredWidth: 46
        Layout.preferredHeight: 46
        showText: false
        thickness: 4
        TapHandler { onTapped: ap.preview() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        QQC2.ToolTip.visible: dialHover.hovered
        QQC2.ToolTip.text: "Preview"
        HoverHandler { id: dialHover }
    }
}

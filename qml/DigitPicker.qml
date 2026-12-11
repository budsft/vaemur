import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A dropdown of digit styles with a live preview that ticks in the chosen
// style (only while its editor tab is the one showing).
RowLayout {
    id: dp

    property string value: "inherit"
    property bool allowInherit: true
    /// What "Default" resolves to, shown in its label and in the preview.
    property string inheritsFrom: Ui.settings.digits
    /// The color Decode flickers in.
    property color accent: Ui.accent
    readonly property var options: (allowInherit
        ? [{ key: "inherit", name: "Default (" + Util.digitName(inheritsFrom) + ")" }]
        : []).concat([{ key: "random", name: "Random" }], Util.digitStyles)
    spacing: 10

    // 0:09 down to 0:00, then round again; Random shows a new style each tick.
    property int tick: 0
    Timer {
        interval: 1000
        repeat: true
        running: dp.visible && dp.enabled
        onTriggered: dp.tick++
    }

    QQC2.ComboBox {
        id: combo
        Layout.fillWidth: true
        model: dp.options
        textRole: "name"
        valueRole: "key"
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(dp.value))
        onActivated: dp.value = currentValue
    }

    Item {
        Layout.preferredWidth: 46
        Layout.preferredHeight: 32
        TimeText {
            anchors.centerIn: parent
            text: Util.formatSeconds(9 - dp.tick % 10)
            style: Util.resolveDigits(dp.value, "inherit", dp.inheritsFrom, dp.tick)
            color: Kirigami.Theme.textColor
            accent: dp.accent
            font.pixelSize: 20
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
}

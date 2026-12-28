import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// A whole number between a minus and a plus, to type over as well.
Row {
    id: stepper

    property int value: 0
    property int from: 0
    property int to: 99
    property string name
    property color accent: Ui.accent
    /// The value → what it shows for it.
    property var label: String
    signal moved(int value)

    function put(v) {
        moved(Math.max(from, Math.min(to, v)))
        number.reset()
    }

    component Step: IconButton {
        id: step
        property int by
        tip: by < 0 ? "Less" : "More"
        size: 28
        enabled: by < 0 ? stepper.value > stepper.from : stepper.value < stepper.to
        opacity: enabled ? 1 : 0.35
        activeFocusOnTab: false
        onClicked: stepper.put(stepper.value + by)
        // A minus, and across it the upright of a plus.
        Repeater {
            model: step.by < 0 ? 1 : 2
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: index ? 1.5 : 10
                height: index ? 10 : 1.5
                antialiasing: true
                color: Kirigami.Theme.textColor
            }
        }
        // Held down, it goes on.
        onPressAndHold: again.start()
        Timer {
            id: again
            interval: 80
            repeat: true
            running: false
            onTriggered: if (step.pressed && step.enabled) stepper.put(stepper.value + step.by); else stop()
        }
    }

    Step { by: -1 }
    FieldText {
        id: number
        width: 46
        accent: stepper.accent
        name: stepper.name
        horizontalAlignment: TextInput.AlignHCenter
        text: stepper.label(stepper.value)
        onFinished: text => /^\d+$/.test(text) ? stepper.put(+text) : reset()
        onStepped: by => stepper.put(stepper.value + by)
    }
    Step { by: 1 }
}

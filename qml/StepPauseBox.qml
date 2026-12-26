import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// Picks the pause between a routine's steps, in half seconds from None to
// 10 s (MAX_STEP_PAUSE_MS in src/model.rs). With `allowInherit`, one below
// None follows Settings.
QQC2.SpinBox {
    id: box

    /// The pause in ms, or -1 for the one in Settings.
    property int pauseMs: 0
    property bool allowInherit: false
    signal picked(int ms)

    function name(ms) { return ms <= 0 ? "None" : (ms / 1000).toLocaleString(Qt.locale(), "f", ms % 1000 ? 1 : 0) + " s" }

    from: allowInherit ? -1 : 0
    to: 20
    value: pauseMs < 0 ? -1 : Math.round(pauseMs / 500)
    onValueModified: picked(value < 0 ? -1 : value * 500)
    // Not typed into, and scrolling past doesn't change it.
    editable: false
    wheelEnabled: activeFocus
    textFromValue: (v, locale) => v < 0 ? "Default (" + name(Ui.settings.step_pause_ms) + ")" : name(v * 500)
    // Wide enough for every text, so it doesn't jump about.
    implicitWidth: allowInherit ? 170 : 110
    Accessible.name: "Pause between steps"
}

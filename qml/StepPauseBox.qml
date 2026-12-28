import QtQuick
import QtQuick.Controls as QQC2
import io.github.budsft.vaemur

// Picks the pause between routines' steps for Settings, in half seconds
// from None to 10 s (MAX_STEP_PAUSE_MS in src/model.rs).
QQC2.SpinBox {
    id: box

    /// The pause in ms.
    property int pauseMs: 0
    signal picked(int ms)

    function name(ms) { return ms <= 0 ? "None" : (ms / 1000).toLocaleString(Qt.locale(), "f", ms % 1000 ? 1 : 0) + " s" }

    from: 0
    to: 20
    value: Math.round(pauseMs / 500)
    onValueModified: picked(value * 500)
    // Not typed into, and scrolling past doesn't change it.
    editable: false
    wheelEnabled: activeFocus
    textFromValue: (v, locale) => name(v * 500)
    // Wide enough for every text, so it doesn't jump about.
    implicitWidth: 110
    Accessible.name: "Pause between steps"
}

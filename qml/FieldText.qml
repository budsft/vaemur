import QtQuick
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// Text to edit in place in a row: plain until pointed at or typed in.
Rectangle {
    id: field

    /// The value it stands for; typing doesn't change it, `edited` and
    /// `finished` report what was typed.
    property string text
    readonly property alias shown: input.text
    property string hint
    property string name
    property string tip
    property bool valid: true
    property color accent: Ui.accent
    property alias horizontalAlignment: input.horizontalAlignment
    signal edited(string text)
    /// Enter was pressed or the field left, with something else in it.
    signal finished(string text)
    signal accepted()
    /// Up (1) or Down (-1) was pressed.
    signal stepped(int by)

    /// Shows the value again, whatever was typed.
    function reset() { input.text = field.text }
    function selectAll() { input.selectAll() }
    function finish() { if (input.text !== text) finished(input.text) }

    onTextChanged: if (input.text !== text) input.text = text
    onActiveFocusChanged: if (activeFocus) input.forceActiveFocus()

    implicitHeight: 28
    radius: 8
    color: input.activeFocus ? Qt.alpha(accent, 0.2)
         : hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.07) : "transparent"

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        verticalAlignment: TextInput.AlignVCenter
        text: field.text
        color: field.valid ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
        selectionColor: Qt.alpha(field.accent, 0.45)
        selectedTextColor: color
        selectByMouse: true
        activeFocusOnTab: true
        clip: true
        maximumLength: 80
        font.pixelSize: 13
        font.features: { "tnum": 1 }
        onTextEdited: field.edited(text)
        onEditingFinished: field.finish()
        onActiveFocusChanged: if (activeFocus) selectAll()
        // Enter stays in the field rather than saving the whole editor.
        Keys.onReturnPressed: { field.finish(); field.accepted() }
        Keys.onEnterPressed: { field.finish(); field.accepted() }
        Keys.onUpPressed: field.stepped(1)
        Keys.onDownPressed: field.stepped(-1)
        Accessible.role: Accessible.EditableText
        Accessible.name: field.name
    }
    Text {
        visible: !input.text.length && !input.preeditText.length
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        text: field.hint
        elide: Text.ElideRight
        color: Kirigami.Theme.textColor
        opacity: 0.4
        font: input.font
    }
    HoverHandler { id: hover; cursorShape: Qt.IBeamCursor }
    Tip { shown: hover.hovered && !input.activeFocus; text: field.tip }
}

import QtQuick
import org.kde.kirigami as Kirigami

// A name written straight onto the panel, centered, with no box around it.
TextInput {
    id: field

    property string hint
    property color accent
    readonly property bool blank: !text.length && !preeditText.length

    color: Kirigami.Theme.textColor
    selectionColor: Qt.alpha(accent, 0.45)
    selectedTextColor: color
    selectByMouse: true
    activeFocusOnTab: true
    clip: true
    maximumLength: 80
    font.pixelSize: 17
    font.weight: Font.DemiBold
    // While blank the cursor waits before the hint, not in the middle of it.
    horizontalAlignment: blank ? TextInput.AlignLeft : TextInput.AlignHCenter
    leftPadding: blank ? Math.max(0, (width - hintText.implicitWidth) / 2) : 0

    Text {
        id: hintText
        visible: field.blank
        x: field.leftPadding
        width: Math.min(implicitWidth, field.width)
        height: field.height
        verticalAlignment: field.verticalAlignment
        text: field.hint
        elide: Text.ElideRight
        color: Kirigami.Theme.textColor
        opacity: 0.4
        font: field.font
    }
    HoverHandler { cursorShape: Qt.IBeamCursor }
    Accessible.role: Accessible.EditableText
    Accessible.name: "Name"
}

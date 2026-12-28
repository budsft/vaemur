import QtQuick
import QtQuick.Controls as QQC2

// A tooltip for its parent, after a moment's rest.
Item {
    property bool shown: false
    property string text
    anchors.fill: parent
    QQC2.ToolTip.visible: shown && text.length > 0
    QQC2.ToolTip.delay: 600
    QQC2.ToolTip.text: text
}

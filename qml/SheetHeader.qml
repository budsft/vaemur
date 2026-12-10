import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

RowLayout {
    id: hdr
    property string title
    property string icon
    property color accent: Ui.accent
    spacing: 10
    Layout.fillWidth: true
    Layout.bottomMargin: 6

    Rectangle {
        visible: hdr.icon.length > 0
        Layout.preferredWidth: 34
        Layout.preferredHeight: 34
        radius: 17
        color: Qt.alpha(hdr.accent, 0.16)
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 20
            height: 20
            source: hdr.icon
            isMask: true
            color: hdr.accent
        }
    }
    Kirigami.Heading {
        Layout.fillWidth: true
        level: 2
        text: hdr.title
        elide: Text.ElideRight
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.budsft.vaemur

// One column of a time picker: numbers to spin through, with a unit below.
ColumnLayout {
    id: wheel
    property alias currentIndex: tumbler.currentIndex
    property alias model: tumbler.model
    property string unit
    /// A value → what the wheel shows for it.
    property var label: Util.pad
    /// It came to rest on a value, or was set to one.
    signal picked()
    spacing: 0

    QQC2.Tumbler {
        id: tumbler
        Layout.preferredWidth: 58
        Layout.preferredHeight: 108
        visibleItemCount: 3
        wrap: true
        onMovingChanged: if (!moving) wheel.picked()
        onCurrentIndexChanged: if (!moving) wheel.picked()
        delegate: Text {
            required property int index
            required property var modelData
            text: wheel.label(modelData)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Kirigami.Theme.textColor
            opacity: 1.0 - Math.abs(QQC2.Tumbler.displacement) / (tumbler.visibleItemCount / 2) * 0.75
            font.pixelSize: 22
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
    QQC2.Label {
        Layout.alignment: Qt.AlignHCenter
        text: wheel.unit
        opacity: 0.6
        font.pointSize: Kirigami.Theme.smallFont.pointSize
    }
}

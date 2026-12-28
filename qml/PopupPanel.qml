import QtQuick
import org.kde.kirigami as Kirigami

// What a list of choices opens on.
Rectangle {
    radius: 14
    color: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.textColor, 0.05))
    border.width: 1
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
}

import QtQuick
import QtQuick.Controls as QQC2

Rectangle {
    color: Qt.rgba(0.11, 0.11, 0.12, 0.86)
    border.width: 0
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.16)
    }
    Rectangle {   // brilho no topo
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: parent.radius * 0.6; rightMargin: parent.radius * 0.6 }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.38) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
        }
    }
}

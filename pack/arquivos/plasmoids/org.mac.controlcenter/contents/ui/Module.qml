// Módulo de vidro da Central de Controle (estilo macOS 27)
import QtQuick

Rectangle {
    id: m
    property bool pressed: false
    radius: Math.min(height / 2, 26)
    color: Qt.rgba(0.13, 0.13, 0.15, 0.62)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)
    // brilho superior do "Liquid Glass"
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.02) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "white"
        opacity: m.pressed ? 0.10 : 0
        Behavior on opacity { NumberAnimation { duration: 90 } }
    }
}

// Botão redondo (ativo = branco, como no macOS)
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: c
    property string icon
    property bool active: false
    property color activeIconColor: "#0a84ff"
    property bool glass: true          // false = círculo sem módulo em volta
    property real iconScale: 0.42
    property string tip: ""
    signal clicked()
    signal rightClicked()

    Module {
        anchors.fill: parent
        visible: c.glass
        radius: width / 2
        pressed: ma.pressed
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: c.glass ? 0 : 0
        radius: width / 2
        color: c.active ? "white" : (c.glass ? "transparent" : Qt.rgba(1, 1, 1, 0.16))
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.round(parent.width * c.iconScale)
        height: width
        source: c.icon
        isMask: true
        color: c.active ? c.activeIconColor : "white"
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: m => m.button === Qt.RightButton ? c.rightClicked() : c.clicked()
    }
    scale: ma.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
}

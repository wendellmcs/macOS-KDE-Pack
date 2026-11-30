// Linha de menu estilo macOS: ícone opcional, texto, atalho (ou ›) à direita, destaque azul ao passar o mouse.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: row
    property string text
    property string icon: ""
    property string shortcut: ""
    property bool submenu: false
    property bool enabled: true
    readonly property bool hovered: ma.containsMouse && enabled
    signal triggered()
    signal entered()

    width: parent ? parent.width : 280
    height: 24

    Rectangle {
        anchors { fill: parent; leftMargin: 5; rightMargin: 5 }
        radius: 7
        color: "#0a63d6"
        visible: row.hovered
    }
    Kirigami.Icon {
        id: ic
        visible: row.icon.length > 0
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: 15; height: 15
        source: row.icon
        isMask: true
        color: "white"
        opacity: row.enabled ? 0.9 : 0.35
    }
    Text {
        x: row.icon.length > 0 ? 40 : 18
        anchors.verticalCenter: parent.verticalCenter
        text: row.text
        color: "white"
        opacity: row.enabled ? 1 : 0.35
        font.pixelSize: 13
    }
    Text {
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        text: row.submenu ? "›" : row.shortcut
        color: row.hovered ? "white" : Qt.rgba(1, 1, 1, 0.45)
        font.pixelSize: row.submenu ? 17 : 12
        font.letterSpacing: row.submenu ? 0 : 1
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: if (containsMouse) row.entered()
        onClicked: if (row.enabled) row.triggered()
    }
}

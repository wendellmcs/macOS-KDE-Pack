// Pílula com círculo + título + subtítulo (Wi‑Fi, Bluetooth, Foco…)
import QtQuick
import QtQuick.Layouts

Module {
    id: p
    property alias icon: circ.icon
    property alias active: circ.active
    property alias activeIconColor: circ.activeIconColor
    property string title
    property string subtitle
    signal toggled()      // clique no círculo
    signal opened()       // clique no resto da pílula

    pressed: body.pressed

    MouseArea {
        id: body
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: p.opened()
    }
    Circle {
        id: circ
        glass: false
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: parent.height - 18
        height: width
        iconScale: 0.5
        onClicked: p.toggled()
    }
    Column {
        anchors.left: circ.right
        anchors.leftMargin: 7
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Text {
            width: parent.width
            text: p.title
            color: "white"
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: text.length > 0
            text: p.subtitle
            color: Qt.rgba(1, 1, 1, 0.68)
            font.pixelSize: 10
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
    }
}

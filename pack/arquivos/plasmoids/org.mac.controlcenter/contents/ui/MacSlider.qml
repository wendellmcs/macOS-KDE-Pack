// Módulo com título e barra deslizante (Tela / Som)
import QtQuick
import org.kde.kirigami as Kirigami

Module {
    id: s
    property string title
    property string leftIcon
    property string rightIcon
    property string buttonIcon: ""
    property real from: 0
    property real to: 100
    property real value: 0
    property bool available: true
    signal moved(real v)
    signal leftClicked()
    signal buttonClicked()

    radius: 22

    Text {
        x: 14; y: 9
        text: s.title
        color: "white"
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }

    Item {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 10
        height: 22

        Kirigami.Icon {
            id: li
            width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            source: s.leftIcon; isMask: true; color: "white"
            opacity: 0.85
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: s.leftClicked() }
        }
        Item {
            id: track
            anchors.left: li.right
            anchors.leftMargin: 8
            anchors.right: ri.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 22
            opacity: s.available ? 1 : 0.4
            readonly property real frac: s.to > s.from ? Math.max(0, Math.min(1, (s.value - s.from) / (s.to - s.from))) : 0
            Rectangle {   // trilho
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 6; radius: 3
                color: Qt.rgba(1, 1, 1, 0.22)
            }
            Rectangle {   // preenchido
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(6, knob.x + knob.width / 2); height: 6; radius: 3
                color: "white"
            }
            Rectangle {   // botão
                id: knob
                width: 20; height: 20; radius: 10
                anchors.verticalCenter: parent.verticalCenter
                x: track.frac * (track.width - width)
                color: "white"
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.12)
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                enabled: s.available
                cursorShape: Qt.PointingHandCursor
                function upd(mx) {
                    const f = Math.max(0, Math.min(1, (mx - 6 - knob.width / 2) / (track.width - knob.width)))
                    s.moved(s.from + f * (s.to - s.from))
                }
                onPressed: m => upd(m.x)
                onPositionChanged: m => { if (pressed) upd(m.x) }
                onWheel: w => s.moved(Math.max(s.from, Math.min(s.to, s.value + (w.angleDelta.y > 0 ? 1 : -1) * (s.to - s.from) / 20)))
            }
        }
        Kirigami.Icon {
            id: ri
            width: 18; height: 18
            anchors.right: btn.visible ? btn.left : parent.right
            anchors.rightMargin: btn.visible ? 8 : 0
            anchors.verticalCenter: parent.verticalCenter
            source: s.rightIcon; isMask: true; color: "white"
            opacity: 0.85
        }
        Circle {
            id: btn
            visible: s.buttonIcon.length > 0
            glass: false
            width: 24; height: 24
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            icon: s.buttonIcon
            iconScale: 0.6
            onClicked: s.buttonClicked()
        }
    }
}

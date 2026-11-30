import QtQuick
import QtQuick.Layouts

// botão em cápsula do alerta de sair (azul = principal)
Rectangle {
    id: b
    property bool primary: false
    property alias text: t.text
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: 28
    radius: 14
    color: primary ? (ma.pressed ? "#0062d1" : "#0a84ff") : Qt.rgba(1, 1, 1, ma.pressed ? 0.24 : (ma.containsMouse ? 0.18 : 0.13))
    Text { id: t; anchors.centerIn: parent; color: "white"; font.pixelSize: 13; font.weight: b.primary ? Font.DemiBold : Font.Normal }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}

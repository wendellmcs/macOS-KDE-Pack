import QtQuick
Item {
    property alias text: t.text
    width: parent ? parent.width : 280; height: 22
    Text { id: t; x: 18; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.45); font.pixelSize: 12; font.weight: Font.DemiBold }
}

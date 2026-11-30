import QtQuick
import QtQuick.Controls as QQC2

Item {
    id: cb
    property string icon
    property string tip
    signal clicked
    width: 52; height: 52
    Glass { anchors.fill: parent; radius: width / 2; color: ma.containsMouse ? Qt.rgba(0.22, 0.22, 0.24, 0.9) : Qt.rgba(0.11, 0.11, 0.12, 0.86) }
    Image { anchors.centerIn: parent; width: 22; height: 22; source: Qt.resolvedUrl("../icons/" + cb.icon + ".png"); fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true; opacity: 0.85 }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: cb.clicked() }
    QQC2.ToolTip.visible: ma.containsMouse
    QQC2.ToolTip.text: cb.tip
    QQC2.ToolTip.delay: 600
}

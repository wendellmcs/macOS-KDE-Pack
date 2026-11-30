// Seletor Cmd+Tab no estilo macOS 27: faixa de vidro arredondada, ícones grandes,
// o selecionado com um quadrado claro e o nome do app embaixo. Baseado no big_icons do KWin (GPL-2.0+).
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWin

KWin.TabBoxSwitcher {
    id: tabBox
    currentIndex: (instantiator.object as MacDialog)?.currentIndex ?? currentIndex

    Instantiator {
        id: instantiator
        active: tabBox.visible
        delegate: MacDialog { }
    }

    component MacDialog: PlasmaCore.Dialog {
        id: dlg
        property alias currentIndex: icons.currentIndex
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Dialog.NoBackground
        visible: tabBox.visible
        flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
        x: tabBox.screenGeometry.x + tabBox.screenGeometry.width * 0.5 - root.width * 0.5
        y: tabBox.screenGeometry.y + tabBox.screenGeometry.height * 0.5 - root.height * 0.5

        readonly property int iconSize: 84
        readonly property int cell: iconSize + 18
        readonly property int pad: 14

        mainItem: Item {
            id: root
            width: Math.min(icons.count, Math.floor(tabBox.screenGeometry.width * 0.9 / dlg.cell)) * dlg.cell + 2 * dlg.pad
            height: dlg.cell + 2 * dlg.pad + 18

            Rectangle {   // vidro
                anchors.fill: parent
                radius: 30
                color: Qt.rgba(0.12, 0.12, 0.13, 0.72)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22; rightMargin: 22 }
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                        GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.35) }
                        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                    }
                }
            }

            ListView {
                id: icons
                x: dlg.pad; y: dlg.pad
                width: parent.width - 2 * dlg.pad
                height: dlg.cell + 18
                orientation: ListView.Horizontal
                interactive: false
                clip: true
                model: tabBox.model
                currentIndex: tabBox.currentIndex
                highlightMoveDuration: 0
                keyNavigationWraps: true
                focus: true

                highlight: Item {
                    Rectangle {
                        width: dlg.cell; height: dlg.cell
                        radius: 22
                        color: Qt.rgba(1, 1, 1, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.10)
                    }
                }

                delegate: Item {
                    id: d
                    required property int index
                    required property var model
                    property string caption: model.caption
                    width: dlg.cell; height: dlg.cell + 18
                    Kirigami.Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: (dlg.cell - height) / 2
                        width: dlg.iconSize; height: dlg.iconSize
                        source: d.model.icon
                    }
                    Text {
                        visible: d.ListView.isCurrentItem
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: dlg.cell + 1
                        width: dlg.cell * 1.6
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: {
                            // nome do app (antes do " — " do título)
                            const c = d.caption || ""
                            const parts = c.split(/ [—–-] /)
                            return parts.length > 1 ? parts[parts.length - 1] : c
                        }
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    TapHandler {
                        onSingleTapped: {
                            if (d.index === icons.currentIndex) { icons.model.activate(d.index); return }
                            icons.currentIndex = d.index
                        }
                        onDoubleTapped: icons.model.activate(d.index)
                    }
                }
            }

            Connections {
                target: tabBox
                function onCurrentIndexChanged() { icons.currentIndex = tabBox.currentIndex }
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Left) icons.decrementCurrentIndex()
                else if (event.key === Qt.Key_Right) icons.incrementCurrentIndex()
            }
        }

        onSceneGraphError: () => {}
    }
}

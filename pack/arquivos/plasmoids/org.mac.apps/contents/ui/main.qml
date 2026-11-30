// "Apps" do macOS 27: janela de vidro flutuante com busca, categorias em cápsulas e grade alfabética.
// Aberta pelo ícone Apps do Dock (atalho Ctrl+Meta+L). O widget fica invisível na barra.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.milou as Milou

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property int winW: 720
    readonly property int winH: 500
    readonly property int cols: 7
    readonly property int iconPx: 50
    property int category: -1          // -1 = todos
    readonly property bool searching: search.text.length > 0

    property double lastHide: 0
    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (win.visible) { win.visible = false; return }
        if (Date.now() - lastHide < 300) return
        search.text = ""; category = -1; grid.positionViewAtBeginning()
        place(); win.visible = true; Qt.callLater(place); win.requestActivate(); search.forceActiveFocus()
    }
    function place() {
        const it = root.compactRepresentationItem
        if (!it) return
        win.x = it.scrX + Math.round((it.scrW - root.winW) / 2)
        win.y = it.scrY + Math.round((it.scrH - root.winH) / 2) - 30
    }

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        flat: true; sorted: true
        showSeparators: false
        showAllApps: true; showAllAppsCategorized: false
        showTopLevelItems: false
        showRecentApps: false; showRecentDocs: false; showRecentFolders: false
        showPowerSession: false; showFavoritesPlaceholder: false
        Component.onCompleted: refresh()
    }
    // linha 0 = todos os apps; linhas 1.. = categorias
    readonly property var allApps: rootModel.count > 0 ? rootModel.modelForRow(0) : null
    readonly property int catCount: Math.max(0, rootModel.count - 1)
    Milou.ResultsModel { id: found; queryString: search.text; singleRunner: "krunner_services"; limit: 60 }

    readonly property var gridModel: searching ? found : (category >= 0 ? rootModel.modelForRow(category + 1) : allApps)
    function launch(i) {
        if (searching) found.run(found.index(i, 0))
        else gridModel.trigger(i, "", null)
        win.visible = false
    }

    fullRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    compactRepresentation: Item {
        readonly property int scrX: Screen.virtualX
        readonly property int scrY: Screen.virtualY
        readonly property int scrW: Screen.width
        readonly property int scrH: Screen.height
        Layout.minimumWidth: 1; Layout.preferredWidth: 1; Layout.maximumWidth: 1
    }

    PlasmaCore.Dialog {
        id: win
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.PopupMenu
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        onVisibleChanged: if (!visible) root.lastHide = Date.now()

        mainItem: Item {
            width: root.winW; height: root.winH
            Keys.onEscapePressed: win.visible = false

            Glass { anchors.fill: parent; radius: 26; color: Qt.rgba(0.12, 0.12, 0.13, 0.94) }

            // ---- cabeçalho: busca com o título "Aplicativos" ----
            Image {
                id: sIcon
                x: 20; y: 20; width: 18; height: 18
                source: Qt.resolvedUrl("../icons/magnifyingglass.png")
                fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true; opacity: 0.7
            }
            TextInput {
                id: search
                anchors { left: sIcon.right; leftMargin: 10; right: parent.right; rightMargin: 20; verticalCenter: sIcon.verticalCenter }
                color: "#ffffff"; selectionColor: "#0a84ff"
                font.pixelSize: 18; clip: true; focus: true
                Text { anchors.fill: parent; text: "Aplicativos"; color: Qt.rgba(1, 1, 1, 0.55); font: search.font; visible: !search.text.length; verticalAlignment: Text.AlignVCenter }
                Keys.onEscapePressed: win.visible = false
                Keys.onReturnPressed: if (grid.count) root.launch(0)
                Keys.onEnterPressed: if (grid.count) root.launch(0)
            }

            // ---- categorias (cápsulas) ----
            ListView {
                id: chips
                visible: !root.searching
                x: 16; y: 54; width: parent.width - 32; height: 28
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                model: root.catCount + 1
                delegate: Rectangle {
                    required property int index
                    readonly property bool sel: (index === 0 && root.category === -1) || (index - 1 === root.category)
                    readonly property bool empty: index > 0 && chipT.text.length === 0
                    visible: !empty
                    height: 26; width: empty ? -6 : chipT.implicitWidth + 22; radius: 13
                    color: sel ? Qt.rgba(1, 1, 1, 0.22) : (chipMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07))
                    Text {
                        id: chipT; anchors.centerIn: parent
                        text: parent.index === 0 ? "Todos" : rootModel.labelForRow(parent.index)
                        color: "#ffffff"; opacity: parent.sel ? 1 : 0.8; font.pixelSize: 12; font.weight: Font.Medium
                    }
                    MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; onClicked: { root.category = parent.index - 1; grid.positionViewAtBeginning() } }
                }
            }

            // ---- grade ----
            GridView {
                id: grid
                x: 12; y: root.searching ? 54 : 92
                width: parent.width - 24; height: parent.height - y - 12
                cellWidth: Math.floor(width / root.cols); cellHeight: 92
                clip: true
                model: root.gridModel
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }
                delegate: Item {
                    id: cell
                    required property int index
                    required property var model
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors.centerIn: parent; width: parent.width - 6; height: parent.height - 4; radius: 14
                        color: Qt.rgba(1, 1, 1, cellMa.containsMouse ? 0.10 : 0)
                    }
                    Kirigami.Icon {
                        id: ico
                        anchors.horizontalCenter: parent.horizontalCenter; y: 8
                        width: root.iconPx; height: root.iconPx
                        source: cell.model.decoration
                    }
                    Text {
                        anchors { top: ico.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.model.display
                        elide: Text.ElideRight
                        color: "#ffffff"; font.pixelSize: 11
                    }
                    MouseArea { id: cellMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.launch(cell.index) }
                }
            }
        }
    }
}

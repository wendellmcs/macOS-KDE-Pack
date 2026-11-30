// Spotlight estilo macOS 27: cápsula de vidro centralizada; ao digitar, vira um painel com resultados grandes.
// A busca usa o Milou/KRunner (mesmos módulos: apps, arquivos, calculadora, configurações...).
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.milou as Milou

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: "Spotlight"
    toolTipSubText: ""

    readonly property int capsuleW: 560
    readonly property int capsuleH: 52
    readonly property int panelW: 680
    readonly property int rowH: 52
    readonly property int maxRows: 8
    readonly property bool hasText: field.text.length > 0
    function ic(n) { return Qt.resolvedUrl("../icons/" + n + ".png") }

    property double lastHide: 0
    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (popup.visible) { popup.visible = false; return }
        if (Date.now() - lastHide < 300) return
        field.text = ""
        place()
        popup.visible = true
        Qt.callLater(place)
        popup.requestActivate()
        field.forceActiveFocus()
    }
    function place() {
        const it = root.compactRepresentationItem
        if (!it) return
        popup.x = it.scrX + Math.round((it.scrW - content.width) / 2)
        popup.y = it.scrY + Math.round(it.scrH * 0.20)
    }
    function hide() { popup.visible = false }

    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
        function run(cmd) { connectSource(cmd) }
    }

    fullRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    compactRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.medium
        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
        Layout.maximumWidth: Kirigami.Units.iconSizes.medium
        readonly property int scrX: Screen.virtualX
        readonly property int scrY: Screen.virtualY
        readonly property int scrW: Screen.width
        readonly property int scrH: Screen.height
        onClicked: root.toggle()
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.max(16, parent.height); height: width
            source: "mac-spotlight"
            isMask: true
            color: Kirigami.Theme.textColor
        }
    }

    // vidro escuro com filete claro no topo (mesmo estilo do Dock)
    PlasmaCore.Dialog {
        id: popup
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.PopupMenu
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        onVisibleChanged: if (!visible) { root.lastHide = Date.now(); field.text = "" }

        mainItem: Item {
            id: content
            width: root.hasText ? root.panelW : root.capsuleW + 3 * (root.capsuleH + 12)
            height: root.hasText ? panel.height : root.capsuleH
            onWidthChanged: if (popup.visible) root.place()
            Keys.onEscapePressed: root.hide()

            // ---------- painel (cápsula vazia ou painel com resultados) ----------
            Glass {
                id: panel
                width: root.hasText ? root.panelW : root.capsuleW
                height: root.hasText ? (root.capsuleH + 1 + (results.count > 0 ? Math.min(results.count, root.maxRows) * root.rowH + 16 : 0)) : root.capsuleH
                radius: root.hasText ? 26 : root.capsuleH / 2
                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                Image {
                    id: lupa
                    x: 18; y: (root.capsuleH - height) / 2
                    width: 20; height: 20
                    source: root.ic("magnifyingglass"); fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
                    opacity: 0.7
                }
                TextInput {
                    id: field
                    anchors { left: lupa.right; leftMargin: 12; right: parent.right; rightMargin: 18 }
                    y: 0; height: root.capsuleH
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#ffffff"
                    selectionColor: "#0a84ff"
                    font.pixelSize: 20
                    font.weight: Font.Normal
                    clip: true
                    focus: true
                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        text: "Busca do Spotlight"
                        color: Qt.rgba(1, 1, 1, 0.45)
                        font: field.font
                        visible: field.text.length === 0
                    }
                    Keys.onDownPressed: results.incrementCurrentIndex()
                    Keys.onUpPressed: results.decrementCurrentIndex()
                    Keys.onReturnPressed: results.runCurrent()
                    Keys.onEnterPressed: results.runCurrent()
                    Keys.onEscapePressed: root.hide()
                }
                Rectangle {   // linha sob o campo
                    visible: root.hasText && results.count > 0
                    x: 18; width: parent.width - 36; y: root.capsuleH; height: 1
                    color: Qt.rgba(1, 1, 1, 0.10)
                }

                ListView {
                    id: results
                    visible: root.hasText
                    x: 8; y: root.capsuleH + 9
                    width: parent.width - 16
                    height: Math.min(count, root.maxRows) * root.rowH
                    clip: true
                    interactive: count > root.maxRows
                    highlightMoveDuration: 0
                    keyNavigationWraps: true
                    model: Milou.ResultsModel {
                        id: model
                        limit: 15
                        queryString: field.text
                        onQueryStringChanged: results.currentIndex = 0
                        onModelReset: results.currentIndex = 0
                    }
                    function runCurrent() {
                        if (count === 0) return
                        model.run(model.index(Math.max(0, currentIndex), 0))
                        root.hide()
                    }
                    highlight: Rectangle { radius: 14; color: Qt.rgba(1, 1, 1, 0.14) }
                    delegate: Item {
                        id: row
                        required property int index
                        required property var model
                        width: results.width; height: root.rowH
                        Kirigami.Icon {
                            id: rowIcon
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 36; height: 36
                            source: row.model.decoration
                        }
                        Text {
                            id: title
                            anchors { left: rowIcon.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                            width: Math.min(implicitWidth, parent.width - x - sub.width - 30)
                            elide: Text.ElideRight
                            text: row.model.display
                            color: "#ffffff"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }
                        Text {
                            id: sub
                            anchors { left: title.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                            text: row.model.subtext ? "— " + row.model.subtext : ""
                            width: Math.min(implicitWidth, 260)
                            elide: Text.ElideRight
                            color: Qt.rgba(1, 1, 1, 0.5)
                            font.pixelSize: 15
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            text: row.model.category || ""
                            visible: row.ListView.isCurrentItem
                            color: Qt.rgba(1, 1, 1, 0.45)
                            font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: results.currentIndex = row.index
                            onClicked: { results.currentIndex = row.index; results.runCurrent() }
                        }
                    }
                }
            }

            // ---------- botões redondos (só com a busca vazia, como no macOS 27) ----------
            Row {
                visible: !root.hasText
                x: root.capsuleW + 12
                spacing: 12
                CircleButton { icon: "square.grid.2x2"; tip: "Apps"; onClicked: { root.hide(); sh.run("@HOME@/.local/bin/abrir-apps") } }
                CircleButton { icon: "folder"; tip: "Arquivos"; onClicked: { root.hide(); sh.run("dolphin") } }
                CircleButton { icon: "doc"; tip: "Recentes"; onClicked: { root.hide(); sh.run("dolphin recentlyused:/files") } }
            }
        }
    }
}

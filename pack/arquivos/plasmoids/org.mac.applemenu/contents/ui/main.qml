// Menu da maçã do macOS 27.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.private.kicker as Kicker
import org.kde.coreaddons as KCoreAddons

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""
    toolTipSubText: ""

    readonly property int menuW: 300
    property double lastHide: 0

    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (menu.visible) { fechar(); return }
        if (Date.now() - lastHide < 250) return
        recentApps.refresh(); recentDocs.refresh()
        menu.visible = true
        menu.requestActivate()
    }
    function fechar() { sub.visible = false; menu.visible = false }
    function run(cmd) { fechar(); sh.connectSource(cmd) }
    function app(id) { run("kstart --application " + id) }
    // loja: Bazaar (Bazzite/Fedora Atomic) ou Discover. kstart com app inexistente fica parado, então só chama o que tem .desktop
    function loja() {
        run("sh -c 'for a in io.github.kolunmi.Bazaar org.kde.discover; do for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $(echo \"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" | tr : \" \"); do [ -f \"$d/applications/$a.desktop\" ] && exec kstart --application $a; done; done'")
    }

    Sessions.SessionManagement { id: sm }
    KCoreAddons.KUser { id: kuser }
    Kicker.RecentUsageModel { id: recentApps; shownItems: Kicker.RecentUsageModel.OnlyApps }
    Kicker.RecentUsageModel { id: recentDocs; shownItems: Kicker.RecentUsageModel.OnlyDocs }

    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
    }

    fullRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    compactRepresentation: MouseArea {
        id: comp
        Layout.minimumWidth: height
        Layout.preferredWidth: height
        onClicked: root.toggle()
        Rectangle {   // realce da maçã com o menu aberto (como no Mac)
            anchors.centerIn: parent
            width: parent.height * 1.25; height: parent.height - 4; radius: height / 2
            color: Qt.rgba(1, 1, 1, menu.visible ? 0.18 : 0)
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            // no Mac a maçã tem 15 px numa barra de 30; aqui o widget tem ~24 (margens do painel) e no
            // mac-apple-logo a maçã ocupa 62% do ícone → ícone da altura do widget ≈ 15 px de maçã
            width: Math.round(parent.height); height: width
            anchors.verticalCenterOffset: -1   // no Mac a maçã fica 1 px acima do centro da barra
            source: "mac-apple-logo"
        }
    }

    // ---------------- menu ----------------
    PlasmaCore.Dialog {
        id: menu
        visualParent: root.compactRepresentationItem
        location: PlasmaCore.Types.TopEdge
        type: PlasmaCore.Dialog.PopupMenu
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint
        onVisibleChanged: if (!visible) { sub.visible = false; root.lastHide = Date.now() }

        mainItem: Column {
            id: col
            width: root.menuW
            topPadding: 5; bottomPadding: 5
            Keys.onEscapePressed: root.fechar()
            focus: true

            MenuRow { text: "Sobre Este Computador"; icon: "computer"; onTriggered: root.app("org.kde.kinfocenter"); onEntered: sub.visible = false }
            Sep {}
            MenuRow { text: "Ajustes do Sistema…"; icon: "configure"; onTriggered: root.app("systemsettings"); onEntered: sub.visible = false }
            MenuRow { text: "App Store"; icon: "system-software-install-symbolic"; onTriggered: root.loja(); onEntered: sub.visible = false }
            Sep {}
            MenuRow {
                id: recRow
                text: "Itens Recentes"; submenu: true
                onEntered: { sub.anchorY = recRow.y; sub.visible = true }
                onTriggered: { sub.anchorY = recRow.y; sub.visible = true }
            }
            Sep {}
            MenuRow { text: "Forçar Encerrar…"; shortcut: "⌥⌘⎋"; onTriggered: root.run("mac-abrir-widget org.mac.forcequit"); onEntered: sub.visible = false }
            Sep {}
            MenuRow { text: "Repousar"; enabled: sm.canSuspend; onTriggered: { root.fechar(); sm.suspend() } onEntered: sub.visible = false }
            MenuRow { text: "Reiniciar…"; onTriggered: { root.fechar(); sm.requestReboot() } onEntered: sub.visible = false }
            MenuRow { text: "Desligar…"; onTriggered: { root.fechar(); sm.requestShutdown() } onEntered: sub.visible = false }
            Sep {}
            MenuRow { text: "Bloquear Tela"; shortcut: "⌃⌘Q"; onTriggered: { root.fechar(); sm.lock() } onEntered: sub.visible = false }
            MenuRow {
                text: "Finalizar Sessão de " + (kuser.fullName || kuser.loginName) + "…"; shortcut: "⇧⌘Q"
                onTriggered: { root.fechar(); sm.requestLogout() } onEntered: sub.visible = false
            }
        }
    }

    // ---------------- submenu Itens Recentes ----------------
    PlasmaCore.Dialog {
        id: sub
        property real anchorY: 0
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.PopupMenu
        flags: Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
        x: menu.x + menu.width - 6
        y: menu.y + anchorY - 5

        mainItem: Column {
            width: 280
            topPadding: 5; bottomPadding: 5
            Cab { text: "Aplicativos" }
            Repeater {
                model: Math.min(8, recentApps.count)
                MenuRow { required property int index; text: recentApps.data(recentApps.index(index, 0), Qt.DisplayRole) || ""
                          icon: ""; onTriggered: { root.fechar(); recentApps.trigger(index, "", null) } }
            }
            MenuRow { visible: recentApps.count === 0; text: "Nenhum"; enabled: false }
            Sep {}
            Cab { text: "Documentos" }
            Repeater {
                model: Math.min(8, recentDocs.count)
                MenuRow { required property int index; text: recentDocs.data(recentDocs.index(index, 0), Qt.DisplayRole) || ""
                          onTriggered: { root.fechar(); recentDocs.trigger(index, "", null) } }
            }
            MenuRow { visible: recentDocs.count === 0; text: "Nenhum"; enabled: false }
        }
    }
}

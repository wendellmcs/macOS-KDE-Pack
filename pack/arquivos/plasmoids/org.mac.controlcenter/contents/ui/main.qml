// Central de Controle estilo macOS 27: módulos de vidro soltos, sem janela por trás.
// Lógica (rede, bluetooth, som, brilho, mídia, foco) baseada em Mkeays501/macos-controlcentre-kde (GPL-3.0).
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kcmutils
import org.kde.bluezqt as BluezQt
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.private.volume
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.private.mpris as Mpris
import org.kde.notificationmanager as Notifications
import QtQml.Models

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: "Central de Controle"
    toolTipSubText: ""

    readonly property int cell: 58          // tamanho do círculo / altura da pílula
    readonly property int gap: 10
    readonly property int cols: 4
    readonly property int panelWidth: cols * cell + (cols - 1) * gap
    function ic(n) { return Qt.resolvedUrl("../icons/" + n + (n.indexOf(".") >= 0 || n === "wifi" ? ".png" : ".svg")) }

    property double lastHide: 0
    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (popup.visible) { popup.visible = false; return }
        if (Date.now() - lastHide < 300) return   // clique que acabou de fechar
        popup.visible = true
        // encosta na direita da tela, como no macOS
        const it = root.compactRepresentationItem
        const scr = it && it.Window.window ? it.Window.window.screen : null
        if (scr) popup.x = scr.virtualX + scr.width - popup.width - 4
        popup.requestActivate()
    }

    // ---------- backends ----------
    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
        function run(cmd) { connectSource(cmd) }
    }
    function closeAnd(f) { popup.visible = false; f() }

    PlasmaNM.NetworkStatus { id: netStatus }
    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.Handler { id: nmHandler }
    PlasmaNM.AvailableDevices { id: availableDevices }
    readonly property bool wifiOn: enabledConnections.wirelessEnabled
    readonly property string wifiText: {
        if (!wifiOn) return "Desativado"
        const t = (netStatus.activeConnections || "").split("\n")[0]
        if (!t.length) return "Não Conectado"
        // "Conectado a XYZ" -> "XYZ"
        const m = t.match(/(?:Conectado a|Connected to)\s+(.*)/i)
        return m ? m[1] : t
    }

    property QtObject bt: BluezQt.Manager
    readonly property bool btOn: bt.bluetoothOperational
    readonly property string btText: {
        if (bt.adapters.length === 0) return "Indisponível"
        if (!btOn) return "Desativado"
        for (let i = 0; i < bt.devices.length; ++i)
            if (bt.devices[i].connected) return bt.devices[i].name
        return "Ativado"
    }
    function toggleBt() {
        const en = !bt.bluetoothOperational
        bt.bluetoothBlocked = !en
        for (let i = 0; i < bt.adapters.length; ++i) bt.adapters[i].powered = en
    }

    Notifications.Settings { id: notif }
    readonly property bool dnd: notif.notificationsInhibitedUntil.getTime() > Date.now() || notif.notificationsInhibitedByApplication
    function toggleDnd() {
        if (dnd) { notif.notificationsInhibitedUntil = undefined; notif.revokeApplicationInhibitions() }
        else { let u = new Date(); u.setFullYear(u.getFullYear() + 1); notif.notificationsInhibitedUntil = u }
        notif.save()
    }

    readonly property var sink: PreferredDevice.sink
    readonly property bool sinkOk: !!sink && sink.name !== "auto_null"
    VolumeFeedback { id: feedback }

    ScreenBrightnessControl { id: bri; isSilent: true }
    readonly property bool briPerDisplay: typeof bri.displays !== "undefined"
    Instantiator {
        id: displays
        model: root.briPerDisplay ? bri.displays : null
        delegate: QtObject {
            required property string displayName
            required property int brightness
            required property int maxBrightness
        }
    }
    readonly property var disp0: displays.count > 0 ? displays.objectAt(0) : null
    readonly property real briMax: briPerDisplay ? (disp0?.maxBrightness ?? 0) : (bri.brightnessMax ?? 0)
    readonly property real briVal: briPerDisplay ? (disp0?.brightness ?? 0) : (bri.brightness ?? 0)
    function setBri(v) {
        const b = Math.round(Math.max(1, Math.min(briMax, v)))
        if (briPerDisplay) bri.setBrightness(disp0.displayName, b); else bri.brightness = b
    }

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing

    property bool darkMode: true
    P5Support.DataSource {
        id: schemeReader
        engine: "executable"
        connectedSources: ["kreadconfig6 --file kdeglobals --group General --key ColorScheme"]
        interval: 0
        onNewData: (src, data) => { root.darkMode = (data.stdout || "").indexOf("Dark") >= 0; disconnectSource(src) }
    }
    function toggleAppearance() {
        darkMode = !darkMode
        sh.run("plasma-apply-colorscheme " + (darkMode ? "SilverGate27Dark" : "SilverGate27"))
    }

    // ---------- ícone na barra ----------
    fullRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    compactRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.medium
        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
        Layout.maximumWidth: Kirigami.Units.iconSizes.medium
        onClicked: root.toggle()
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.max(16, parent.height); height: width
            source: "mac-controlcenter-sf"
            isMask: true
            color: Kirigami.Theme.textColor
        }
    }

    // ---------- popup sem fundo ----------
    PlasmaCore.Dialog {
        id: popup
        visualParent: root.compactRepresentationItem
        location: PlasmaCore.Types.TopEdge
        type: PlasmaCore.Dialog.PopupMenu
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        onVisibleChanged: if (!visible) root.lastHide = Date.now()

        mainItem: Item {
            id: content
            width: root.panelWidth + 12
            height: grid.implicitHeight + 12
            Keys.onEscapePressed: popup.visible = false
            focus: true

            opacity: popup.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }

            GridLayout {
                id: grid
                x: 6; y: 6
                width: root.panelWidth
                columns: root.cols
                columnSpacing: root.gap
                rowSpacing: root.gap

                // ---- coluna esquerda: Wi‑Fi / Bluetooth / AirDrop ----
                Pill {
                    Layout.row: 0; Layout.column: 0; Layout.columnSpan: 2
                    Layout.preferredWidth: 2 * root.cell + root.gap; Layout.preferredHeight: root.cell
                    icon: root.ic("wifi"); active: root.wifiOn
                    activeIconColor: root.wifiText === "Não Conectado" ? "#8e8e93" : "#0a84ff"
                    title: "Wi‑Fi"; subtitle: root.wifiText
                    onToggled: nmHandler.enableWireless(!root.wifiOn)
                    onOpened: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_networkmanagement"))
                }
                Pill {
                    Layout.row: 1; Layout.column: 0; Layout.columnSpan: 2
                    Layout.preferredWidth: 2 * root.cell + root.gap; Layout.preferredHeight: root.cell
                    icon: root.ic("bt"); active: root.btOn
                    title: "Bluetooth"; subtitle: root.btText
                    onToggled: root.toggleBt()
                    onOpened: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_bluetooth"))
                }
                Pill {
                    Layout.row: 2; Layout.column: 0; Layout.columnSpan: 2
                    Layout.preferredWidth: 2 * root.cell + root.gap; Layout.preferredHeight: root.cell
                    icon: root.ic("airdrop"); active: true
                    title: "Celular"; subtitle: "KDE Connect"
                    onToggled: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_kdeconnect"))
                    onOpened: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_kdeconnect"))
                }

                // ---- Tocando agora ----
                Module {
                    Layout.row: 0; Layout.column: 2; Layout.columnSpan: 2; Layout.rowSpan: 2
                    Layout.preferredWidth: 2 * root.cell + root.gap
                    Layout.preferredHeight: 2 * root.cell + root.gap
                    radius: 26
                    Item {
                        anchors.fill: parent
                        anchors.margins: 12
                        Rectangle {
                            id: art
                            width: 34; height: 34; radius: 7
                            color: Qt.rgba(1, 1, 1, 0.14)
                            clip: true
                            Image {
                                anchors.fill: parent
                                source: root.player?.artUrl || ""
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }
                            Kirigami.Icon {
                                anchors.centerIn: parent; width: 18; height: 18
                                source: root.ic("music"); isMask: true; color: "white"
                                visible: !(root.player?.artUrl)
                            }
                        }
                        Column {
                            anchors.left: parent.left; anchors.right: parent.right
                            anchors.bottom: controls.top; anchors.bottomMargin: 4
                            Text {
                                width: parent.width
                                text: root.player?.track || "Nada tocando"
                                color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: root.player?.artist || root.player?.identity || ""
                                color: Qt.rgba(1, 1, 1, 0.65); font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        Row {
                            id: controls
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            spacing: 14
                            opacity: root.player ? 1 : 0.4
                            Repeater {
                                model: [
                                    { i: "previous", f: () => root.player.Previous() },
                                    { i: root.playing ? "pause" : "play", f: () => root.player.PlayPause() },
                                    { i: "next", f: () => root.player.Next() }
                                ]
                                Kirigami.Icon {
                                    required property var modelData
                                    width: 20; height: 20
                                    source: root.ic(modelData.i); isMask: true; color: "white"
                                    MouseArea { anchors.fill: parent; anchors.margins: -6; enabled: !!root.player; onClicked: parent.modelData.f() }
                                }
                            }
                        }
                    }
                }

                // ---- Visão geral / Espelhar ----
                Circle {
                    Layout.row: 2; Layout.column: 2
                    Layout.preferredWidth: root.cell; Layout.preferredHeight: root.cell
                    icon: root.ic("overview")
                    onClicked: root.closeAnd(() => sh.run("dbus-send --session --dest=org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:Overview"))
                }
                Circle {
                    Layout.row: 2; Layout.column: 3
                    Layout.preferredWidth: root.cell; Layout.preferredHeight: root.cell
                    icon: root.ic("rectangle.on.rectangle")
                    onClicked: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_kscreen"))
                }

                // ---- Aparência / Captura / Foco ----
                Circle {
                    Layout.row: 3; Layout.column: 0
                    Layout.preferredWidth: root.cell; Layout.preferredHeight: root.cell
                    icon: root.ic("circle.lefthalf.filled"); active: root.darkMode; activeIconColor: "#1c1c1e"
                    onClicked: root.toggleAppearance()
                }
                Circle {
                    Layout.row: 3; Layout.column: 1
                    Layout.preferredWidth: root.cell; Layout.preferredHeight: root.cell
                    icon: root.ic("screenshot")
                    onClicked: root.closeAnd(() => sh.run("spectacle -r"))
                }
                Pill {
                    Layout.row: 3; Layout.column: 2; Layout.columnSpan: 2
                    Layout.preferredWidth: 2 * root.cell + root.gap; Layout.preferredHeight: root.cell
                    icon: root.ic("moon.fill"); active: root.dnd; activeIconColor: "#5e5ce6"
                    title: "Foco"; subtitle: root.dnd ? "Não Perturbe" : ""
                    onToggled: root.toggleDnd()
                    onOpened: root.toggleDnd()
                }

                // ---- Tela ----
                MacSlider {
                    Layout.row: 4; Layout.column: 0; Layout.columnSpan: 4
                    Layout.preferredWidth: root.panelWidth; Layout.preferredHeight: 64
                    title: "Tela"
                    leftIcon: root.ic("sun-small"); rightIcon: root.ic("sun.max.fill")
                    available: bri.isBrightnessAvailable && root.briMax > 0
                    from: 0; to: Math.max(1, root.briMax); value: root.briVal
                    onMoved: v => root.setBri(v)
                }

                // ---- Som ----
                MacSlider {
                    Layout.row: 5; Layout.column: 0; Layout.columnSpan: 4
                    Layout.preferredWidth: root.panelWidth; Layout.preferredHeight: 64
                    title: "Som"
                    leftIcon: root.ic("vol-low"); rightIcon: root.ic("speaker.wave.3.fill")
                    buttonIcon: root.ic("airplayvideo")
                    available: root.sinkOk
                    from: 0; to: 100
                    value: root.sinkOk ? (root.sink.muted ? 0 : Math.round(root.sink.volume / PulseAudio.NormalVolume * 100)) : 0
                    onMoved: v => {
                        if (!root.sinkOk) return
                        root.sink.muted = false
                        root.sink.volume = Math.round(v * PulseAudio.NormalVolume / 100)
                    }
                    onLeftClicked: if (root.sinkOk) root.sink.muted = !root.sink.muted
                    onButtonClicked: root.closeAnd(() => KCMLauncher.openSystemSettings("kcm_pulseaudio"))
                }
            }
        }
    }
}

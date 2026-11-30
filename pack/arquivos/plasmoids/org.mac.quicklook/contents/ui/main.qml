// Visualização rápida estilo macOS (Quick Look): Ctrl+Espaço no Dolphin mostra o arquivo selecionado.
// Esc / Espaço / Ctrl+Espaço fecham; setas passam para o arquivo vizinho; Enter abre no app padrão.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property string helper: "@HOME@/.local/bin/mac-quicklook-info"
    readonly property int headerH: 40
    property var f: ({ ok: false })
    property double lastHide: 0
    property int imgW: 0
    property int imgH: 0

    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }

    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (win.visible) { win.visible = false; return }
        if (Date.now() - lastHide < 300) return
        sh.run(helper + " sel")
    }
    function go(step) {
        if (!f.ok || f.siblings.length < 2) return
        const i = (f.index + step + f.siblings.length) % f.siblings.length
        sh.run(helper + " info " + q(f.dir + "/" + f.siblings[i]))
    }
    function openDefault() { sh.run("xdg-open " + q(f.path)); win.visible = false }

    function show(d) {
        if (!d.ok) return
        imgW = 0; imgH = 0
        f = d
        place()
        if (!win.visible) { win.visible = true; Qt.callLater(place) }
        win.requestActivate()
        body.forceActiveFocus()
    }

    // tamanho da janela conforme o conteúdo (como o Quick Look: imagem no tamanho dela, até ~75% da tela)
    readonly property int maxW: Math.round(scr.w * 0.62)
    readonly property int maxH: Math.round(scr.h * 0.80) - headerH
    property var scr: ({ x: 0, y: 0, w: 1536, h: 960 })
    readonly property size contentSize: {
        const k = f.kind
        if (k === "image" && imgW > 0) {
            const s = Math.min(1, maxW / imgW, maxH / imgH)
            return Qt.size(Math.max(320, Math.round(imgW * s)), Math.max(200, Math.round(imgH * s)))
        }
        if (k === "image") return Qt.size(Math.min(maxW, 900), Math.min(maxH, 600))
        if (k === "video") {
            const v = loader.item && loader.item.videoSize ? loader.item.videoSize : Qt.size(0, 0)
            if (v.width > 0) { const s = Math.min(1, maxW / v.width, maxH / v.height); return Qt.size(Math.round(v.width * s), Math.round(v.height * s)) }
            return Qt.size(Math.min(maxW, 960), Math.min(maxH, 540))
        }
        if (k === "pdf") return Qt.size(Math.min(maxW, 720), maxH)
        if (k === "text") return Qt.size(Math.min(maxW, 700), Math.min(maxH, 760))
        return Qt.size(440, 220)          // pasta, áudio e outros: cartão com ícone grande
    }
    function place() {
        const it = root.compactRepresentationItem
        if (it) scr = { x: it.scrX, y: it.scrY, w: it.scrW, h: it.scrH }
        win.x = scr.x + Math.round((scr.w - frame.width) / 2)
        win.y = scr.y + Math.round((scr.h - frame.height) / 2)
    }

    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src, data) => {
            disconnectSource(src)
            if (src.indexOf(root.helper) !== 0) return
            try { root.show(JSON.parse(data.stdout)) } catch (e) {}
        }
        function run(cmd) { connectSource(cmd) }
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
        onVisibleChanged: if (!visible) { root.lastHide = Date.now(); loader.active = false } else loader.active = true

        mainItem: Item {
            id: frame
            width: root.contentSize.width + 8
            height: root.contentSize.height + root.headerH + 4
            onWidthChanged: root.place()
            onHeightChanged: root.place()

            Glass { anchors.fill: parent; radius: 22; color: Qt.rgba(0.11, 0.11, 0.12, 0.96) }

            // ---- cabeçalho ----
            Row {
                id: lights
                x: 14; anchors.verticalCenter: header.verticalCenter; spacing: 8
                Rectangle {     // fechar
                    width: 14; height: 14; radius: 7; color: Qt.rgba(1, 1, 1, closeMa.containsMouse ? 0.55 : 0.32)
                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 8; font.bold: true; color: "#1c1c1e" }
                    MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.visible = false }
                }
            }
            Item { id: header; x: 0; y: 0; width: parent.width; height: root.headerH }
            Text {
                anchors { left: lights.right; leftMargin: 12; right: openBtn.left; rightMargin: 12; verticalCenter: header.verticalCenter }
                text: root.f.name || ""
                color: "#f5f5f7"; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideMiddle
            }
            Rectangle {
                id: openBtn
                anchors { right: parent.right; rightMargin: 8; verticalCenter: header.verticalCenter }
                height: 26; radius: 13; width: openT.implicitWidth + 24
                color: Qt.rgba(1, 1, 1, openMa.containsMouse ? 0.20 : 0.12)
                visible: !!root.f.ok
                Text {
                    id: openT; anchors.centerIn: parent
                    text: root.f.app ? "Abrir com " + root.f.app : "Abrir"
                    color: "#f5f5f7"; font.pixelSize: 12; font.weight: Font.Medium
                }
                MouseArea { id: openMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.openDefault() }
            }

            // ---- conteúdo ----
            Rectangle {
                id: body
                x: 4; y: root.headerH; width: root.contentSize.width; height: root.contentSize.height
                radius: 18; color: (root.f.kind === "text") ? "#1e1e1e" : (root.f.kind === "pdf" ? "#2a2a2c" : "transparent")
                clip: true
                focus: true
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Escape || (e.key === Qt.Key_Space)) { win.visible = false; e.accepted = true }
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) { root.go(1); e.accepted = true }
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) { root.go(-1); e.accepted = true }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.openDefault(); e.accepted = true }
                }

                Loader {
                    id: loader
                    anchors.fill: parent
                    active: false
                    sourceComponent: {
                        switch (root.f.kind) {
                        case "image": return imageC
                        case "video": return mediaC
                        case "audio": return cardC
                        case "pdf": return pdfC
                        case "text": return textC
                        default: return cardC
                        }
                    }
                }
            }
        }
    }

    Component {
        id: imageC
        AnimatedImage {
            source: root.f.ok ? root.url(root.f.path) : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true; mipmap: true; cache: false
            onStatusChanged: if (status === Image.Ready) { root.imgW = sourceSize.width; root.imgH = sourceSize.height }
        }
    }
    Component {
        id: mediaC
        MediaView { source: root.url(root.f.path); audio: root.f.kind === "audio" }
    }
    Component {
        id: pdfC
        PdfView { source: root.url(root.f.path) }
    }
    Component {
        id: textC
        QQC2.ScrollView {
            QQC2.TextArea {
                text: root.f.text || ""
                readOnly: true; wrapMode: TextEdit.Wrap
                color: "#e8e8ea"; selectByMouse: true
                font.family: root.f.mime && root.f.mime.indexOf("markdown") < 0 && root.f.mime !== "text/plain" ? "monospace" : Kirigami.Theme.defaultFont.family
                font.pixelSize: 13
                leftPadding: 22; rightPadding: 22; topPadding: 18; bottomPadding: 18
                background: null
            }
        }
    }
    Component {
        id: cardC
        Item {
            Loader {   // áudio toca em segundo plano no cartão
                active: root.f.kind === "audio"
                sourceComponent: MediaView { source: root.url(root.f.path); audio: true; visible: false }
            }
            Kirigami.Icon {
                id: bigIcon
                x: 24; anchors.verticalCenter: parent.verticalCenter
                width: 128; height: 128
                source: root.f.icon || "unknown"
                fallback: root.f.kind === "folder" ? "folder" : "unknown"
            }
            Column {
                anchors { left: bigIcon.right; leftMargin: 20; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                spacing: 6
                Text { width: parent.width; text: root.f.name || ""; color: "#ffffff"; font.pixelSize: 17; font.weight: Font.DemiBold; elide: Text.ElideMiddle }
                Text { text: root.f.size || ""; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 12 }
                Text { text: "Modificado: " + (root.f.mtime || ""); color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 12 }
            }
        }
    }
}

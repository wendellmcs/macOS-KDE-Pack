// Relógio da barra de menus do macOS: "Sáb. 28 de nov.  21:58".
// Clique abre a Central de Notificações: coluna de cartões de vidro à direita, como no macOS 27.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import QtQuick.Window
import org.kde.notificationmanager as NotificationManager

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: now.toLocaleDateString(Qt.locale("pt_BR"), "dddd, d 'de' MMMM 'de' yyyy")
    toolTipSubText: ""

    property date now: new Date()
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    function cap(s) { return s.length ? s.charAt(0).toUpperCase() + s.slice(1) : s }
    readonly property string text: cap(now.toLocaleDateString(Qt.locale("pt_BR"), "ddd d 'de' MMM")) + "  " + Qt.formatTime(now, "HH:mm")

    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
    }


    // ---------- Central de Notificações ----------
    property double lastHide: 0
    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (nc.visible) { nc.visible = false; return }
        if (Date.now() - lastHide < 300) return
        place(); nc.visible = true; Qt.callLater(place); nc.requestActivate()
    }
    function place() {
        const it = root.compactRepresentationItem
        if (!it) return
        nc.x = it.scrX + it.scrW - ncContent.width - 8
        nc.y = it.scrY + 36
    }
    function when(d) {
        if (!d) return ""
        const diff = (Date.now() - d.getTime()) / 60000
        if (diff < 1) return "agora"
        if (diff < 60) return "há " + Math.floor(diff) + " min"
        const t = new Date(); const y = new Date(); y.setDate(t.getDate() - 1)
        if (d.toDateString() === t.toDateString()) return Qt.formatTime(d, "HH:mm")
        if (d.toDateString() === y.toDateString()) return "Ontem, " + Qt.formatTime(d, "HH:mm")
        return d.toLocaleDateString(Qt.locale("pt_BR"), "d 'de' MMM")
    }

    NotificationManager.Notifications {
        id: notifModel
        showExpired: true
        showDismissed: true
        showJobs: false
        showNotifications: true
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
        limit: 60
    }

    PlasmaCore.Dialog {
        id: nc
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.PopupMenu
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        onVisibleChanged: if (!visible) root.lastHide = Date.now()

        mainItem: Item {
            id: ncContent
            readonly property int maxH: (root.compactRepresentationItem ? root.compactRepresentationItem.scrH : 900) - 60
            width: 356
            height: Math.min(maxH, list.contentHeight + 52)
            Keys.onEscapePressed: nc.visible = false
            focus: true

            ListView {
                id: list
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: footer.top; bottomMargin: 8 }
                spacing: 8
                clip: true
                model: notifModel
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: card
                    required property int index
                    required property var model
                    width: list.width
                    height: col.implicitHeight + 24
                    Rectangle {
                        anchors.fill: parent
                        radius: 20
                        color: hover.hovered ? Qt.rgba(0.22, 0.22, 0.23, 0.86) : Qt.rgba(0.16, 0.16, 0.17, 0.82)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                    }
                    HoverHandler { id: hover }
                    Kirigami.Icon {
                        id: appIcon
                        x: 12; y: 12
                        width: 34; height: 34
                        source: card.model.applicationIconName || card.model.iconName || "preferences-desktop-notification"
                    }
                    Column {
                        id: col
                        x: appIcon.x + appIcon.width + 10; y: 12
                        width: card.width - x - 12
                        spacing: 1
                        Item {
                            width: parent.width; height: titleT.implicitHeight
                            Text {
                                id: titleT
                                width: parent.width - timeT.implicitWidth - 8
                                text: card.model.summary || card.model.applicationName || ""
                                color: "#ffffff"; font.pixelSize: 13; font.weight: Font.DemiBold
                                elide: Text.ElideRight; textFormat: Text.PlainText
                            }
                            Text {
                                id: timeT
                                anchors.right: parent.right
                                text: root.when(card.model.updated || card.model.created)
                                color: Qt.rgba(1, 1, 1, 0.5); font.pixelSize: 11
                            }
                        }
                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: card.model.body || ""
                            color: Qt.rgba(1, 1, 1, 0.86); font.pixelSize: 13
                            wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                            textFormat: Text.StyledText
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            const idx = notifModel.index(card.index, 0)
                            if (card.model.hasDefaultAction) notifModel.invokeDefaultAction(idx, NotificationManager.Notifications.Close)
                            nc.visible = false
                        }
                    }
                    Rectangle {   // botão fechar (aparece ao passar o mouse, como no Mac)
                        visible: hover.hovered
                        x: -4; y: -4; width: 20; height: 20; radius: 10
                        color: Qt.rgba(0.3, 0.3, 0.32, 0.95)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.2)
                        Text { anchors.centerIn: parent; text: "✕"; color: "#ffffff"; font.pixelSize: 10 }
                        MouseArea { anchors.fill: parent; onClicked: notifModel.close(notifModel.index(card.index, 0)) }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: "Nenhuma notificação"
                    color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 14
                }
            }

            Rectangle {
                id: footer
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                width: clearT.implicitWidth + 28; height: 28; radius: 14
                color: clearMa.containsMouse ? Qt.rgba(0.26, 0.26, 0.28, 0.9) : Qt.rgba(0.16, 0.16, 0.17, 0.82)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
                Text { id: clearT; anchors.centerIn: parent; text: list.count ? "Limpar notificações" : "Ajustes de notificações"; color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 12 }
                MouseArea {
                    id: clearMa; anchors.fill: parent; hoverEnabled: true
                    onClicked: {
                        if (list.count) notifModel.clear(NotificationManager.Notifications.ClearExpired | NotificationManager.Notifications.ClearDismissed)
                        else { nc.visible = false; sh.connectSource("systemsettings kcm_notifications") }
                    }
                }
            }
        }
    }

    fullRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    compactRepresentation: MouseArea {
        Layout.minimumWidth: label.implicitWidth + 12
        Layout.preferredWidth: label.implicitWidth + 12
        readonly property int scrX: Screen.virtualX
        readonly property int scrY: Screen.virtualY
        readonly property int scrW: Screen.width
        readonly property int scrH: Screen.height
        onClicked: root.toggle()
        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            color: Kirigami.Theme.textColor
            font: Kirigami.Theme.defaultFont
        }
    }
}

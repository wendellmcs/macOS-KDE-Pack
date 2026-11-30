// "Forçar Encerrar Aplicativos" estilo macOS (Alt+Meta+Esc = ⌥⌘Esc).
// Lista os apps abertos (um por app), seleciona e "Forçar Encerrar" mata o processo (kill -9) após confirmar.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property int winW: 380
    readonly property int winH: 318
    property int current: 0
    property bool confirming: false
    property double lastHide: 0

    onExpandedChanged: if (root.expanded) { root.expanded = false; Qt.callLater(root.toggle) }
    function toggle() {
        if (win.visible) { win.visible = false; return }
        if (Date.now() - lastHide < 300) return
        confirming = false
        current = 0
        place()
        win.visible = true
        Qt.callLater(place)
        win.requestActivate()
        list.forceActiveFocus()
    }
    function place() {
        const it = root.compactRepresentationItem
        if (!it) return
        win.x = it.scrX + Math.round((it.scrW - root.winW) / 2)
        win.y = it.scrY + Math.round((it.scrH - root.winH) / 2) - 60
    }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        sortMode: TaskManager.TasksModel.SortAlpha
        filterByVirtualDesktop: false
        filterByScreen: false
        filterByActivity: false
        filterMinimized: false
        filterNotMinimized: false
        filterNotMaximized: false
        filterHidden: false
        launchInPlace: false
        separateLaunchers: false
        hideActivatedLaunchers: true
        launcherList: []
    }

    // pids de um app (o grupo e as janelas dele)
    function pidsOf(row) {
        const idx = tasks.index(row, 0)
        const pids = {}
        const p = tasks.data(idx, TaskManager.AbstractTasksModel.AppPid)
        if (p > 0) pids[p] = true
        const n = tasks.rowCount(idx)
        for (let i = 0; i < n; i++) {
            const c = tasks.data(tasks.index(i, 0, idx), TaskManager.AbstractTasksModel.AppPid)
            if (c > 0) pids[c] = true
        }
        return Object.keys(pids)
    }
    function nameOf(row) { return tasks.data(tasks.index(row, 0), TaskManager.AbstractTasksModel.AppName) || tasks.data(tasks.index(row, 0), Qt.DisplayRole) || "" }
    function forceQuit() {
        const pids = pidsOf(current)
        if (pids.length) sh.run("kill -KILL " + pids.join(" "))
        confirming = false
    }

    P5Support.DataSource {
        id: sh
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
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
        type: PlasmaCore.Dialog.Normal
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        onVisibleChanged: if (!visible) root.lastHide = Date.now()

        mainItem: Item {
            width: root.winW; height: root.winH
            Keys.onEscapePressed: root.confirming ? (root.confirming = false) : (win.visible = false)

            Glass { anchors.fill: parent; radius: 16; color: Qt.rgba(0.16, 0.16, 0.17, 0.97) }

            // barra de título com semáforo
            Row {
                x: 13; y: 13; spacing: 9
                Repeater {
                    model: ["#ff5f57", "#3d3d3f", "#3d3d3f"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        width: 13; height: 13; radius: 6.5; color: modelData
                        MouseArea { anchors.fill: parent; enabled: parent.index === 0; onClicked: win.visible = false }
                    }
                }
            }
            Text {
                x: 84; y: 10
                text: "Forçar Encerrar Aplicativos"
                color: Qt.rgba(1, 1, 1, 0.88); font.pixelSize: 13; font.weight: Font.DemiBold
            }

            Text {
                x: 22; y: 48; width: parent.width - 44
                text: "Se um app não responder por algum tempo, selecione-o abaixo e clique em Forçar Encerrar."
                color: "white"; font.pixelSize: 13; wrapMode: Text.WordWrap; lineHeight: 1.05
            }

            // lista
            Rectangle {
                x: 22; y: 92; width: parent.width - 44; height: 168
                radius: 6; color: Qt.rgba(0, 0, 0, 0.28)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.08)
                ListView {
                    id: list
                    anchors { fill: parent; margins: 4 }
                    clip: true
                    model: tasks
                    currentIndex: root.current
                    boundsBehavior: Flickable.StopAtBounds
                    QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }
                    keyNavigationEnabled: true
                    onCurrentIndexChanged: root.current = currentIndex
                    Keys.onReturnPressed: root.confirming = true
                    delegate: Rectangle {
                        required property int index
                        required property var decoration
                        required property string display
                        required property var model
                        width: ListView.view.width; height: 22
                        radius: 4
                        color: index === root.current ? "#0058d0" : "transparent"
                        Kirigami.Icon { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; source: parent.decoration }
                        Text {
                            x: 28; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 34
                            text: parent.model.AppName || parent.display
                            color: "white"; font.pixelSize: 13; elide: Text.ElideRight
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.current = parent.index; onDoubleClicked: root.confirming = true }
                    }
                }
            }

            Text {
                x: 22; y: 274; width: 200
                text: "Você pode abrir esta janela pressionando Alt + Meta + Esc."
                color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 11; wrapMode: Text.WordWrap
            }
            Rectangle {
                anchors { right: parent.right; rightMargin: 22; top: parent.top; topMargin: 272 }
                width: fqT.implicitWidth + 28; height: 28; radius: 14
                color: list.count > 0 ? (fqMa.pressed ? "#0062d1" : "#0a84ff") : Qt.rgba(1, 1, 1, 0.12)
                Text { id: fqT; anchors.centerIn: parent; text: "Forçar Encerrar"; color: "white"; font.pixelSize: 13; font.weight: Font.Medium }
                MouseArea { id: fqMa; anchors.fill: parent; enabled: list.count > 0; onClicked: root.confirming = true }
            }

            // confirmação (como a folha do Mac)
            Rectangle {
                anchors.fill: parent; radius: 16
                visible: root.confirming
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors.centerIn: parent
                    width: 260; height: cCol.implicitHeight + 28; radius: 14
                    color: Qt.rgba(0.20, 0.20, 0.21, 0.99); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
                    ColumnLayout {
                        id: cCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 8
                        Text {
                            Layout.fillWidth: true
                            text: "Deseja forçar o encerramento de “" + root.nameOf(root.current) + "”?"
                            color: "white"; font.pixelSize: 13; font.weight: Font.Bold; wrapMode: Text.WordWrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Você perderá as alterações não salvas."
                            color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 12; wrapMode: Text.WordWrap
                        }
                        RowLayout {
                            Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
                            Rectangle {
                                Layout.fillWidth: true; height: 28; radius: 14; color: Qt.rgba(1, 1, 1, cMa.pressed ? 0.24 : 0.14)
                                Text { anchors.centerIn: parent; text: "Cancelar"; color: "white"; font.pixelSize: 13 }
                                MouseArea { id: cMa; anchors.fill: parent; onClicked: root.confirming = false }
                            }
                            Rectangle {
                                Layout.fillWidth: true; height: 28; radius: 14; color: okMa.pressed ? "#0062d1" : "#0a84ff"
                                Text { anchors.centerIn: parent; text: "Forçar Encerrar"; color: "white"; font.pixelSize: 13; font.weight: Font.Medium }
                                MouseArea { id: okMa; anchors.fill: parent; onClicked: root.forceQuit() }
                            }
                        }
                    }
                }
            }
        }
    }
}

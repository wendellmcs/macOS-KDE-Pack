/*
    Alerta de sair estilo macOS 27: painel de vidro pequeno no centro, foto, pergunta em negrito,
    contagem regressiva e botões em cápsula (principal azul + Cancelar).
    Mantém as mesmas ações do LogoutControls original do Plasma.
    Base: plasma-workspace (GPL-2.0-or-later).
*/
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import org.kde.plasma.components as PlasmaComponents
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami

import org.kde.plasma.private.sessions

Item {
    id: controls
    anchors.fill: parent

    readonly property Item hostRoot: parent
    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault
    readonly property int secs: Math.max(0, Math.ceil(hostRoot.remainingTime))

    opacity: 0
    onHostRootChanged: fadeIn.restart()   // trocou de tela (Logout.qml move os controles)
    Component.onCompleted: fadeIn.start()  // 1ª exibição: sem isso o painel ficava invisível com uma tela só
    NumberAnimation { id: fadeIn; target: controls; property: "opacity"; from: 0; to: 1; duration: 160; easing.type: Easing.OutQuad }

    KCoreAddons.KUser { id: kuser }
    SessionsModel { id: otherSessionsModel; includeUnusedSessions: false; includeOwnSession: false }

    // ação principal conforme o tipo pedido
    readonly property string titleText: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot: return "Tem certeza de que deseja reiniciar o computador agora?"
        case ShutdownType.ShutdownTypeHalt: return "Tem certeza de que deseja desligar o computador agora?"
        case ShutdownType.ShutdownTypeNone: return "Tem certeza de que deseja encerrar todos os aplicativos e finalizar a sessão agora?"
        default: return "O que você deseja fazer?"
        }
    }
    readonly property string bodyText: {
        if (!hostRoot.countingDown) return ""
        const s = secs + (secs === 1 ? " segundo." : " segundos.")
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot: return "Se você não fizer nada, o computador será reiniciado automaticamente em " + s
        case ShutdownType.ShutdownTypeHalt: return "Se você não fizer nada, o computador será desligado automaticamente em " + s
        default: return "Se você não fizer nada, o sistema finalizará a sua sessão automaticamente em " + s
        }
    }
    readonly property string mainText: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot: return softwareUpdatePending ? "Atualizar e Reiniciar" : "Reiniciar"
        case ShutdownType.ShutdownTypeHalt: return softwareUpdatePending ? "Atualizar e Desligar" : "Desligar"
        default: return "Finalizar Sessão"
        }
    }
    function doMain() { (hostRoot.currentAction)() }

    // painel
    Item {
        id: panel
        width: 260
        height: col.implicitHeight + 32
        anchors.centerIn: parent

        RectangularGlow {
            anchors.fill: glass; glowRadius: 26; spread: 0.1; cornerRadius: glass.radius + glowRadius
            color: Qt.rgba(0, 0, 0, 0.45)
        }
        Rectangle {
            id: glass
            anchors.fill: parent
            radius: 22
            color: Qt.rgba(0.17, 0.17, 0.18, 0.93)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.13)
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16; topMargin: 18 }
            spacing: 0

            // foto (ou silhueta cinza, como no Mac)
            Item {
                Layout.preferredWidth: 64; Layout.preferredHeight: 64
                Rectangle {
                    anchors.fill: parent; radius: 32; visible: !face.visible
                    gradient: Gradient { GradientStop { position: 0; color: "#a4a8ae" } GradientStop { position: 1; color: "#7b7f86" } }
                    Text { anchors.centerIn: parent; text: (kuser.fullName || kuser.loginName || "").split(" ").filter(w => w.length).slice(0, 2).map(w => w[0].toUpperCase()).join(""); color: "white"; font.pixelSize: 24; font.weight: Font.DemiBold }
                }
                Image {
                    id: face
                    anchors.fill: parent
                    source: kuser.faceIconUrl
                    visible: status === Image.Ready
                    sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                    layer.effect: OpacityMask { maskSource: Rectangle { width: 64; height: 64; radius: 32 } }
                }
            }

            Text {
                Layout.fillWidth: true; Layout.topMargin: 14
                text: controls.titleText
                color: "white"; font.pixelSize: 13; font.weight: Font.Bold
                wrapMode: Text.WordWrap; lineHeight: 1.1
            }
            Text {
                Layout.fillWidth: true; Layout.topMargin: 8
                visible: text.length > 0
                text: controls.bodyText
                color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            Text {
                Layout.fillWidth: true; Layout.topMargin: 8
                visible: otherSessionsModel.count > 0 && sdtype !== ShutdownType.ShutdownTypeNone
                text: otherSessionsModel.count === 1 ? "Outro usuário está com a sessão aberta e pode perder trabalho."
                                                     : otherSessionsModel.count + " usuários estão com a sessão aberta e podem perder trabalho."
                color: Qt.rgba(1, 1, 1, 0.7); font.pixelSize: 11; wrapMode: Text.WordWrap
            }

            // botões
            ColumnLayout {
                Layout.fillWidth: true; Layout.topMargin: 14
                spacing: 8

                MacButton {   // tipo específico (sair / reiniciar / desligar): uma ação principal azul
                    visible: !controls.showAllOptions
                    primary: true; text: controls.mainText
                    onClicked: controls.doMain()
                }
                // menu geral (Ctrl+Alt+Del): todas as opções, a principal é Desligar
                MacButton { visible: controls.showAllOptions && maysd; primary: true; text: "Desligar"; onClicked: controls.hostRoot.haltRequested() }
                MacButton { visible: controls.showAllOptions && maysd; text: "Reiniciar"; onClicked: controls.hostRoot.rebootRequested() }
                MacButton { visible: controls.showAllOptions && spdMethods.SuspendState; text: "Repouso"; onClicked: controls.hostRoot.sleepRequested() }
                MacButton { visible: controls.showAllOptions && canLogout; text: "Finalizar Sessão"; onClicked: controls.hostRoot.logoutRequested() }
                MacButton { text: "Cancelar"; onClicked: controls.hostRoot.cancelRequested() }
            }
        }
    }

    Keys.onReturnPressed: controls.showAllOptions ? controls.hostRoot.haltRequested() : controls.doMain()
    Keys.onEnterPressed: controls.showAllOptions ? controls.hostRoot.haltRequested() : controls.doMain()
    focus: true
}

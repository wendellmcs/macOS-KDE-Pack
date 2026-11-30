/*
    Bloco de desbloqueio estilo macOS 27: foto redonda, nome e campo "Digite a Senha" em cápsula,
    centralizados na parte de baixo da tela. Mantém a mesma interface (propriedades/sinais) do
    MainBlock original do Plasma, para o LockScreenUi continuar funcionando igual.
    Base: plasma-workspace (LGPL-2.0-or-later).
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import Qt5Compat.GraphicalEffects

FocusScope {
    id: sessionManager

    // ---- mesma API do MainBlock original ----
    property alias passwordInputVisible: passwordLayout.visible
    readonly property alias mainPasswordBox: passwordBox
    property bool lockScreenUiVisible: false
    property alias showPassword: passwordBox.showPassword
    property alias notificationMessage: notificationsLabel.text
    property list<Item> actionItems
    property bool actionItemsVisible: false
    property var userListModel
    property alias userList: userListDummy
    property bool showUserList: true
    property Item authenticationTypeItem: null
    property int visibleBoundary: mapFromItem(passwordBox, 0, 0).y + passwordBox.height + Kirigami.Units.smallSpacing
    default property alias _children: extras.children

    signal passwordResult(string password)
    signal userSelected()

    function playHighlightAnimation() { bounce.start() }
    function startLogin() {
        const password = passwordBox.text
        unlockFocus.forceActiveFocus()
        passwordResult(password)
    }

    readonly property var user: userListModel && userListModel.count > 0 ? userListModel.get(0) : null

    Item { id: userListDummy; y: 1; function incrementCurrentIndex() {} function decrementCurrentIndex() {} }
    Item { id: unlockFocus; activeFocusOnTab: false }

    ColumnLayout {
        id: block
        anchors.horizontalCenter: parent.horizontalCenter
        // como no Mac: foto a ~83% da altura da tela
        y: Math.round(sessionManager.height * 0.80) - 60
        spacing: 0

        // foto
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 56; implicitHeight: 56
            // sem foto: círculo cinza com as iniciais, como o avatar padrão do Mac
            Rectangle {
                anchors.fill: parent; radius: width / 2; visible: !face.visible
                gradient: Gradient {
                    GradientStop { position: 0; color: "#a5a9b0" }
                    GradientStop { position: 1; color: "#7c8087" }
                }
                Text {
                    anchors.centerIn: parent
                    readonly property string n: sessionManager.user ? (sessionManager.user.realName || sessionManager.user.name) : ""
                    text: n.split(" ").filter(w => w.length).slice(0, 2).map(w => w[0].toUpperCase()).join("")
                    color: "white"; font.pixelSize: 22; font.weight: Font.DemiBold
                }
            }
            Image {
                id: face
                anchors.fill: parent
                visible: false
                source: sessionManager.user ? sessionManager.user.icon : ""
                sourceSize: Qt.size(112, 112)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                onStatusChanged: visible = (status === Image.Ready)
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: Rectangle { width: 56; height: 56; radius: 28 } }
            }
        }
        // nome
        PlasmaComponents3.Label {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            text: sessionManager.user ? (sessionManager.user.realName || sessionManager.user.name) : ""
            color: "white"
            font.pixelSize: 15; font.weight: Font.DemiBold
            textFormat: Text.PlainText
        }

        // senha + "?"
        RowLayout {
            id: passwordLayout
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 14
            Layout.leftMargin: 28        // compensa o "?" à direita para o campo ficar centralizado
            spacing: 8

            PlasmaComponents3.TextField {
                id: passwordBox
                property bool showPassword: false
                echoMode: showPassword ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                Layout.preferredWidth: 168
                Layout.preferredHeight: 30
                text: PasswordSync.password
                placeholderText: "Digite a Senha"
                placeholderTextColor: Qt.rgba(1, 1, 1, 0.55)
                color: "white"
                font.pixelSize: 13
                leftPadding: 12; rightPadding: 12
                focus: true
                cursorVisible: visible
                background: Rectangle {
                    radius: height / 2
                    color: Qt.rgba(1, 1, 1, passwordBox.activeFocus ? 0.24 : 0.18)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
                }
                onAccepted: if (sessionManager.lockScreenUiVisible) sessionManager.startLogin()

                Connections {
                    target: root
                    function onClearPassword() {
                        passwordBox.forceActiveFocus()
                        passwordBox.text = ""
                        passwordBox.text = Qt.binding(() => PasswordSync.password)
                    }
                    function onNotificationRepeated() { sessionManager.playHighlightAnimation() }
                }
                Keys.onEnterPressed: sessionManager.startLogin()
            }
            Binding { target: PasswordSync; property: "password"; value: passwordBox.text }

            // botão "?" do Mac (aqui: entra / desbloqueia)
            Rectangle {
                implicitWidth: 20; implicitHeight: 20; radius: 10
                color: "transparent"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.75)
                Text { anchors.centerIn: parent; text: passwordBox.text.length ? "→" : "?"; color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 12; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: sessionManager.startLogin() }
            }
        }

        Item {   // tipos de autenticação (digital etc.), só se houver mais de um
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            implicitWidth: sessionManager.authenticationTypeItem ? sessionManager.authenticationTypeItem.implicitWidth : 0
            implicitHeight: sessionManager.authenticationTypeItem && sessionManager.authenticationTypeItem.visible ? sessionManager.authenticationTypeItem.implicitHeight : 0
            children: sessionManager.authenticationTypeItem ? [sessionManager.authenticationTypeItem] : []
        }

        PlasmaComponents3.Label {
            id: notificationsLabel
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.maximumWidth: 360
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Qt.rgba(1, 1, 1, 0.85)
            font.pixelSize: 12
            textFormat: Text.PlainText
            visible: text.length > 0
        }

        ColumnLayout { id: extras; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 360; Layout.topMargin: 10 }
    }

    SequentialAnimation {
        id: bounce
        PropertyAnimation { target: notificationsLabel; property: "opacity"; to: 0.4; duration: 120 }
        PropertyAnimation { target: notificationsLabel; property: "opacity"; to: 1; duration: 120 }
    }
}

// vídeo ou áudio: começa tocando; clique pausa/continua; barra fina de progresso embaixo
import QtQuick
import QtMultimedia

Item {
    id: m
    property string source
    property bool audio: false
    property alias player: player
    property size videoSize: Qt.size(0, 0)

    MediaPlayer {
        id: player
        source: m.source
        videoOutput: out
        audioOutput: AudioOutput {}
        loops: MediaPlayer.Infinite
        onMetaDataChanged: {
            const r = player.metaData.value(MediaMetaData.Resolution)
            if (r && r.width > 0) m.videoSize = r
        }
        Component.onCompleted: play()
    }
    VideoOutput { id: out; anchors.fill: parent; visible: !m.audio }

    Text {
        visible: m.audio
        anchors.centerIn: parent
        text: player.playbackState === MediaPlayer.PlayingState ? "❚❚" : "▶"
        color: "white"; font.pixelSize: 40; opacity: 0.8
    }
    Rectangle {   // progresso
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
        height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.25)
        Rectangle {
            height: parent.height; radius: 2; color: "white"
            width: player.duration > 0 ? parent.width * player.position / player.duration : 0
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: player.playbackState === MediaPlayer.PlayingState ? player.pause() : player.play()
    }
    Component.onDestruction: player.stop()
}

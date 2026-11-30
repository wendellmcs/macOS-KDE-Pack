import QtQuick
import QtCore
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: "NoBackground"
    toolTipMainText: "Lixeira"

    readonly property string iconDir: StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/mac-layout/icons/"

    FolderListModel {
        id: trash
        folder: StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/Trash/files"
        showDirs: true
        showHidden: true
    }

    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
    }

    fullRepresentation: Item {
        Layout.preferredWidth: Math.max(height, 62)
        Layout.minimumWidth: Math.max(height, 62)
        Layout.maximumWidth: Math.max(height, 62)
        Layout.preferredHeight: 999
        Layout.fillHeight: true

        Kirigami.Icon {
            id: ico
            anchors.centerIn: parent
            width: Math.round(Math.max(parent.height, 40) * 1.0)
            roundToIconSize: false
            isMask: false
            height: width
            source: root.iconDir + (trash.count > 0 ? "mac-trash-full-real.png" : "mac-trash-real.png")
            scale: area.pressed ? 0.88 : (area.containsMouse ? 1.06 : 1.0)
            Behavior on scale { NumberAnimation { duration: 120 } }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: run.connectSource("dolphin trash:/")
        }
    }
}

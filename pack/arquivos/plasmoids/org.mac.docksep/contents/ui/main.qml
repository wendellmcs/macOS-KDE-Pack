import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: "NoBackground"
    fullRepresentation: Item {
        Layout.preferredWidth: 13
        Layout.minimumWidth: 13
        Layout.maximumWidth: 13
        Layout.fillHeight: true
        Rectangle {
            anchors.centerIn: parent
            width: 1
            height: parent.height * 0.62
            color: "#ffffff"
            opacity: 0.30
        }
    }
}

import QtQuick
import QtQuick.Pdf

Item {
    property string source
    PdfDocument { id: doc; source: parent.source }
    PdfMultiPageView {
        anchors.fill: parent
        document: doc
    }
}

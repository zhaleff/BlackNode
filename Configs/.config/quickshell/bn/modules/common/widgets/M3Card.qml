import qs.modules.common
import QtQuick

// M3E card surface: one reusable container, content owns its layout.
Rectangle {
    id: root

    property real padding: 16

    default property alias content: contentItem.data

    implicitWidth: contentItem.childrenRect.width + root.padding * 2
    implicitHeight: contentItem.childrenRect.height + root.padding * 2
    radius: 24
    color: Appearance.m3colors.m3surfaceContainerHigh
    clip: true

    Item {
        id: contentItem
        anchors.fill: parent
        anchors.margins: root.padding
    }
}

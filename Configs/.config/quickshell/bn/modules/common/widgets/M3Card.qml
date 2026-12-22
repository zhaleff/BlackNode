import qs.modules.common
import QtQuick

// M3E card surface: one reusable container, content owns its layout.
Rectangle {
    id: root

    property real padding: 16
    property bool selected: false

    default property alias content: contentItem.data

    implicitWidth: contentItem.childrenRect.width + root.padding * 2
    implicitHeight: contentItem.childrenRect.height + root.padding * 2
    radius: 24
    color: Appearance.m3colors.m3surfaceContainerHigh
    border.width: selected ? 1 : 0
    border.color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.55)
    clip: true

    Behavior on border.width {
        NumberAnimation { duration: 140 }
    }

    Item {
        id: contentItem
        anchors.fill: parent
        anchors.margins: root.padding
    }
}

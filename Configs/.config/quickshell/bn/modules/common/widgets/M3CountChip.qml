import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Small tonal chip shared by the hero summary and the section counters.
Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property color containerColor: Appearance.m3colors.m3surfaceContainerHighest
    property color contentColor: Appearance.m3colors.m3onSurfaceVariant

    implicitWidth: chipRow.implicitWidth + 14
    implicitHeight: 22
    radius: 11
    color: root.containerColor

    Behavior on color {
        ColorAnimation { duration: 220 }
    }

    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: 4

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon.length > 0
            text: root.icon
            iconSize: 12
            color: root.contentColor
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text.length > 0
            text: root.text
            font.pixelSize: 10
            font.weight: 600
            color: root.contentColor
        }
    }
}

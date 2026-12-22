import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// M3E filter chip: compact, 8dp shape, check when selected.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool selected: false

    signal clicked()

    implicitWidth: chipRow.implicitWidth + 24
    implicitHeight: 32
    radius: 8
    color: root.selected
        ? Appearance.m3colors.m3secondaryContainer
        : "transparent"
    border.width: root.selected ? 0 : 1
    border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.7)
    scale: chipMouse.pressed ? 0.96 : 1
    opacity: root.enabled ? 1 : 0.38

    Behavior on scale {
        NumberAnimation { duration: 100 }
    }
    Behavior on color {
        ColorAnimation { duration: 140 }
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Appearance.m3colors.m3onSurface
        opacity: !root.selected && chipHover.hovered ? 0.06 : 0
        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: 6

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.selected || root.icon.length > 0
            text: root.selected ? "check" : root.icon
            iconSize: 15
            color: root.selected
                ? Appearance.m3colors.m3onSecondaryContainer
                : Appearance.m3colors.m3onSurfaceVariant
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            font.pixelSize: 12
            font.weight: 600
            color: root.selected
                ? Appearance.m3colors.m3onSecondaryContainer
                : Appearance.m3colors.m3onSurfaceVariant
        }
    }

    HoverHandler {
        id: chipHover
        enabled: root.enabled
    }

    MouseArea {
        id: chipMouse
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}

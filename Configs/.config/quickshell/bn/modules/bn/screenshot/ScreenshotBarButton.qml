// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Rectangle {
    id: root
    property string icon
    property string label
    property bool active: false
    readonly property bool hovered: mouseArea.containsMouse
    signal clicked()

    implicitHeight: 48
    implicitWidth: buttonRow.implicitWidth + 38
    width: implicitWidth
    height: implicitHeight
    radius: 12
    color: active
        ? Appearance.m3colors.m3primary
        : hovered
            ? Qt.rgba(Appearance.m3colors.m3primary.r, Appearance.m3colors.m3primary.g, Appearance.m3colors.m3primary.b, 0.12)
            : "transparent"

    border.width: 1
    border.color: active
        ? "transparent"
        : Qt.rgba(
            Appearance.m3colors.m3outlineVariant.r,
            Appearance.m3colors.m3outlineVariant.g,
            Appearance.m3colors.m3outlineVariant.b,
            0.45
        )

    Behavior on color {
        ColorAnimation { duration: 140 }
    }
    Behavior on scale {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    scale: mouseArea.pressed ? 0.97 : 1

    Row {
        id: buttonRow
        anchors.centerIn: parent
        spacing: 9

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            iconSize: 20
            fill: root.active ? 1 : 0
            color: root.active ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnSurface
            text: root.icon
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.active ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnSurface
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: root.active ? 600 : 500
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

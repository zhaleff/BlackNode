// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property string icon
    property string label
    property bool active: false
    readonly property bool hovered: hoverHandler.hovered
    signal clicked()

    implicitHeight: 44
    implicitWidth: root.active ? activeWidth : collapsedWidth
    width: implicitWidth
    height: implicitHeight
    scale: mouseArea.pressed ? 0.94 : 1

    readonly property real collapsedWidth: 44
    readonly property real activeWidth: contentRow.implicitWidth + 36

    Behavior on width {
        NumberAnimation {
            duration: 150
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: root.active || root.hovered ? height / 2 : 12
        color: root.active
            ? Appearance.m3colors.m3primary
            : root.hovered
                ? Qt.rgba(
                    Appearance.m3colors.m3primary.r,
                    Appearance.m3colors.m3primary.g,
                    Appearance.m3colors.m3primary.b,
                    0.12
                )
                : "transparent"

        Behavior on radius {
            NumberAnimation {
                duration: 150
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: root.active ? 8 : 0

        Behavior on spacing {
            NumberAnimation {
                duration: 150
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            iconSize: 20
            fill: root.active ? 1 : 0
            color: root.active
                ? Appearance.m3colors.m3onPrimary
                : root.hovered
                    ? Appearance.m3colors.m3primary
                    : Qt.rgba(
                        Appearance.colors.colOnLayer0.r,
                        Appearance.colors.colOnLayer0.g,
                        Appearance.colors.colOnLayer0.b,
                        0.62
                    )
            text: root.icon
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            width: root.active ? implicitWidth : 0
            clip: true
            opacity: root.active ? 1 : 0
            color: Appearance.m3colors.m3onPrimary
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: 600

            Behavior on width {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

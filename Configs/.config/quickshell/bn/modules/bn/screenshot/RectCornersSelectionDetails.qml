// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    required property real regionX
    required property real regionY
    required property real regionWidth
    required property real regionHeight
    required property real mouseX
    required property real mouseY
    required property color color
    required property color overlayColor
    property bool showAimLines: true

    readonly property bool hasRegion: regionWidth > 0 && regionHeight > 0

    Rectangle {
        z: 1
        x: 0
        y: 0
        width: parent.width
        height: Math.max(0, root.regionY)
        color: root.overlayColor
    }

    Rectangle {
        z: 1
        x: 0
        y: root.regionY + root.regionHeight
        width: parent.width
        height: Math.max(0, parent.height - (root.regionY + root.regionHeight))
        color: root.overlayColor
    }

    Rectangle {
        z: 1
        x: 0
        y: root.regionY
        width: Math.max(0, root.regionX)
        height: root.regionHeight
        color: root.overlayColor
    }

    Rectangle {
        z: 1
        x: root.regionX + root.regionWidth
        y: root.regionY
        width: Math.max(0, parent.width - (root.regionX + root.regionWidth))
        height: root.regionHeight
        color: root.overlayColor
    }

    Rectangle {
        id: selectionBorder
        z: 9
        visible: root.hasRegion
        x: Math.round(root.regionX)
        y: Math.round(root.regionY)
        width: Math.round(root.regionWidth)
        height: Math.round(root.regionHeight)
        color: "transparent"
        border.width: 1
        border.color: root.color
    }

    Rectangle {
        visible: root.hasRegion
        z: 10
        x: Math.round(root.regionX) - width / 2
        y: Math.round(root.regionY) - height / 2
        width: 8
        height: 8
        radius: height / 2
        color: root.color
    }
    Rectangle {
        visible: root.hasRegion
        z: 10
        x: Math.round(root.regionX + root.regionWidth) - width / 2
        y: Math.round(root.regionY) - height / 2
        width: 8
        height: 8
        radius: height / 2
        color: root.color
    }
    Rectangle {
        visible: root.hasRegion
        z: 10
        x: Math.round(root.regionX) - width / 2
        y: Math.round(root.regionY + root.regionHeight) - height / 2
        width: 8
        height: 8
        radius: height / 2
        color: root.color
    }
    Rectangle {
        visible: root.hasRegion
        z: 10
        x: Math.round(root.regionX + root.regionWidth) - width / 2
        y: Math.round(root.regionY + root.regionHeight) - height / 2
        width: 8
        height: 8
        radius: height / 2
        color: root.color
    }

    Rectangle {
        z: 11
        visible: root.hasRegion
        anchors {
            top: selectionBorder.bottom
            right: selectionBorder.right
            margins: 6
        }
        implicitWidth: dimensionText.implicitWidth + 20
        implicitHeight: 26
        radius: height / 2
        color: Appearance.colors.colPrimary
        border.width: 0

        StyledText {
            id: dimensionText
            anchors.centerIn: parent
            text: `${Math.round(root.regionWidth)} × ${Math.round(root.regionHeight)}`
            color: Appearance.m3colors.m3onPrimary
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.weight: 500
        }
    }

    Rectangle {
        visible: root.showAimLines && (root.regionWidth > 0 || root.regionHeight > 0)
        opacity: 0.15
        z: 2
        x: root.mouseX
        anchors {
            top: parent.top
            bottom: parent.bottom
        }
        width: 1
        color: root.color
    }

    Rectangle {
        visible: root.showAimLines && (root.regionWidth > 0 || root.regionHeight > 0)
        opacity: 0.15
        z: 2
        y: root.mouseY
        anchors {
            left: parent.left
            right: parent.right
        }
        height: 1
        color: root.color
    }
}

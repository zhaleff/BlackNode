// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    required property var clientDimensions

    property bool targeted: false
    property color borderColor
    property color fillColor: "transparent"
    property string text: ""
    property int cornerRadius: 8
    property color idleBorderColor: Qt.rgba(1, 1, 1, 0.28)

    x: clientDimensions.at[0]
    y: clientDimensions.at[1]
    width: clientDimensions.size[0]
    height: clientDimensions.size[1]

    z: 2
    radius: root.cornerRadius
    color: root.fillColor
    border.width: root.targeted ? 2 : 1
    border.color: root.targeted
        ? Appearance.withAlpha(root.borderColor, 0.85)
        : root.idleBorderColor

    Behavior on color {
        ColorAnimation { duration: 180 }
    }
    Behavior on border.width {
        NumberAnimation { duration: 180 }
    }

    Rectangle {
        id: badge
        anchors {
            top: parent.top
            left: parent.left
            margins: 10
        }
        implicitWidth: badgeRow.implicitWidth + 20
        width: Math.min(implicitWidth, Math.max(0, root.width - 20))
        implicitHeight: 30
        radius: height / 2
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: Qt.rgba(
            Appearance.colors.colOutlineVariant.r,
            Appearance.colors.colOutlineVariant.g,
            Appearance.colors.colOutlineVariant.b,
            0.4
        )

        visible: opacity > 0
        opacity: root.targeted ? 1 : 0
        scale: root.targeted ? 1 : 0.9

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutBack
                easing.overshoot: 1.2
            }
        }

        RowLayout {
            id: badgeRow
            anchors {
                fill: parent
                leftMargin: 10
                rightMargin: 10
            }
            spacing: 6

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: "web_asset"
                iconSize: 14
                color: Appearance.m3colors.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.text
                elide: Text.ElideRight
                maximumLineCount: 1
                wrapMode: Text.NoWrap
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: 500
                color: Appearance.m3colors.m3onSurface
            }
        }
    }
}

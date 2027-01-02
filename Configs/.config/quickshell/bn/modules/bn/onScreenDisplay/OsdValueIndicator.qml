// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

/**
 * Self-sizing OSD pill: one consistent inner padding around icon + content,
 * with width driven by the actual label/value instead of a fixed bar width.
 */
Item {
    id: root
    required property real value
    required property string icon
    required property string name
    property bool rotateIcon: false
    property bool scaleIcon: false
    property bool showProgress: true
    property real nameMaxWidth: 280
    property alias from: valueProgressBar.from
    property alias to: valueProgressBar.to

    property real horizontalPadding: 14
    property real verticalPadding: 10
    property real itemSpacing: 12
    property real iconBoxSize: 38

    // Progress pills (volume, brightness, gamma) keep a stable bar width;
    // text-only pills shrink/grow to their label.
    readonly property real contentWidth: root.showProgress
        ? Appearance.sizes.osdWidth
        : valueRow.implicitWidth

    implicitWidth: valueIndicator.implicitWidth + 2 * Appearance.sizes.elevationMargin
    implicitHeight: valueIndicator.implicitHeight + 2 * Appearance.sizes.elevationMargin

    Rectangle {
        id: valueIndicator
        anchors {
            fill: parent
            margins: Appearance.sizes.elevationMargin
        }
        radius: Appearance.rounding.full
        color: Appearance.colors.colLayer0
        implicitWidth: root.contentWidth + root.horizontalPadding * 2
        implicitHeight: valueRow.implicitHeight + root.verticalPadding * 2

        RowLayout {
            id: valueRow
            anchors {
                fill: parent
                leftMargin: root.horizontalPadding
                rightMargin: root.horizontalPadding
                topMargin: root.verticalPadding
                bottomMargin: root.verticalPadding
            }
            spacing: root.itemSpacing

            Item {
                Layout.preferredWidth: root.iconBoxSize
                Layout.preferredHeight: root.iconBoxSize
                Layout.alignment: Qt.AlignVCenter

                CookieShape {
                    id: cookie
                    anchors.fill: parent
                    points: 7 // M3E Cookie7Sided
                    color: Appearance.m3colors.m3primary
                }

                MaterialSymbol {
                    anchors {
                        centerIn: parent
                        alignWhenCentered: !root.rotateIcon
                    }
                    color: Appearance.m3colors.m3onPrimary
                    renderType: Text.QtRendering

                    text: root.icon
                    iconSize: 18 + 8 * (root.scaleIcon ? value : 1)
                    rotation: 180 * (root.rotateIcon ? value : 0)

                    Behavior on iconSize {
                        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
                    }
                    Behavior on rotation {
                        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
                    }
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: root.showProgress
                spacing: 5

                RowLayout {
                    Layout.fillWidth: root.showProgress
                    spacing: 6

                    StyledText {
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                        Layout.maximumWidth: root.nameMaxWidth
                        elide: Text.ElideRight
                        text: root.name
                    }

                    StyledText {
                        visible: root.showProgress
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                        Layout.leftMargin: valueProgressBar.height / 2
                        Layout.rightMargin: valueProgressBar.height / 2
                        text: Math.round(root.value * 100)
                    }
                }

                StyledProgressBar {
                    id: valueProgressBar
                    visible: root.showProgress
                    Layout.fillWidth: true
                    Layout.leftMargin: valueProgressBar.height / 2
                    Layout.rightMargin: valueProgressBar.height / 2
                    value: root.value
                }
            }
        }
    }
}

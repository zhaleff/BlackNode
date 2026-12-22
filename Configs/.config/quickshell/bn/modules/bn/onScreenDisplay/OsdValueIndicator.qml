// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

Item {
    id: root
    required property real value
    required property string icon
    required property string name
    property bool rotateIcon: false
    property bool scaleIcon: false
    property bool showProgress: true
    property bool fitContent: false
    property real nameMaxWidth: 0
    property alias from: valueProgressBar.from
    property alias to: valueProgressBar.to

    property real valueIndicatorVerticalPadding: 9
    property real valueIndicatorLeftPadding: 10
    property real valueIndicatorRightPadding: 20

    implicitWidth: (fitContent ? valueRow.implicitWidth : Appearance.sizes.osdWidth) + 2 * Appearance.sizes.elevationMargin
    implicitHeight: valueIndicator.implicitHeight + 2 * Appearance.sizes.elevationMargin

    Rectangle {
        id: valueIndicator
        anchors {
            fill: parent
            margins: Appearance.sizes.elevationMargin
        }
        radius: Appearance.rounding.full
        color: Appearance.colors.colLayer0

        implicitWidth: valueRow.implicitWidth
        implicitHeight: valueRow.implicitHeight

        RowLayout {
            id: valueRow
            Layout.margins: 10
            anchors.fill: parent
            spacing: 10

            Item {
                implicitWidth: 38
                implicitHeight: 38
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: valueIndicatorLeftPadding
                Layout.topMargin: valueIndicatorVerticalPadding
                Layout.bottomMargin: valueIndicatorVerticalPadding

                Canvas {
                    id: cookie
                    anchors.centerIn: parent
                    width: 38
                    height: 38
                    antialiasing: true
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.fillStyle = Appearance.m3colors.m3primary;
                        const cx = width / 2;
                        const cy = height / 2;
                        const petals = 7; // ShapeCookies7
                        const centerRadius = 8.5;
                        const petalDistance = 11.5;
                        const petalRadius = 7;
                        ctx.beginPath();
                        ctx.arc(cx, cy, centerRadius, 0, Math.PI * 2);
                        ctx.fill();
                        for (let i = 0; i < petals; i++) {
                            const angle = i * (Math.PI * 2 / petals);
                            ctx.beginPath();
                            ctx.arc(
                                cx + Math.cos(angle) * petalDistance,
                                cy + Math.sin(angle) * petalDistance,
                                petalRadius,
                                0,
                                Math.PI * 2
                            );
                            ctx.fill();
                        }
                    }
                    Connections {
                        target: Appearance.m3colors
                        function onM3primaryChanged() {
                            cookie.requestPaint();
                        }
                    }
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
                Layout.rightMargin: valueIndicatorRightPadding
                spacing: 5

                RowLayout {
                    Layout.leftMargin: valueProgressBar.height / 2
                    Layout.rightMargin: valueProgressBar.height / 2

                    StyledText {
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                        Layout.fillWidth: true
                        Layout.maximumWidth: root.nameMaxWidth > 0 ? root.nameMaxWidth : Number.POSITIVE_INFINITY
                        elide: root.nameMaxWidth > 0 ? Text.ElideRight : Text.ElideNone
                        text: root.name
                    }

                    StyledText {
                        visible: root.showProgress
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                        Layout.fillWidth: false
                        text: Math.round(root.value * 100)
                    }
                }

                StyledProgressBar {
                    id: valueProgressBar
                    visible: root.showProgress
                    Layout.fillWidth: true
                    value: root.value
                }
            }
        }
    }
}

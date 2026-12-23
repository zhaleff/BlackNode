// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * Scroll regions at the top corners of every screen.
 * Left corner scrolls brightness, right corner scrolls volume. Hovering the
 * corner reveals a Cookie7 with the matching icon; it fades when the pointer
 * leaves.
 */
Scope {
    id: root

    component CornerWindow: PanelWindow {
        id: corner
        required property var targetScreen
        required property bool isLeft

        screen: targetScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:screenCorners"
        WlrLayershell.layer: WlrLayer.Overlay

        anchors {
            top: true
            left: isLeft
            right: !isLeft
        }

        implicitWidth: Config.options.screenCorners.regionWidth
        implicitHeight: 120

        mask: Region {
            item: scrollArea
        }

        MouseArea {
            id: scrollArea
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: Config.options.screenCorners.regionHeight
            hoverEnabled: true
            acceptedButtons: Qt.NoButton

            onWheel: wheel => {
                const up = wheel.angleDelta.y > 0;
                if (corner.isLeft) {
                    if (up) Brightness.increaseBrightness();
                    else Brightness.decreaseBrightness();
                } else {
                    if (up) Audio.incrementVolume();
                    else Audio.decrementVolume();
                }
                wheel.accepted = true;
            }
        }

        M3CookieBadge {
            id: badge

            readonly property bool shown: scrollArea.containsMouse

            size: 30
            points: 7
            icon: corner.isLeft
                ? "light_mode"
                : (Audio.sink?.audio.muted ? "volume_off" : "volume_up")
            containerColor: corner.isLeft
                ? Appearance.m3colors.m3primaryContainer
                : Appearance.m3colors.m3secondaryContainer
            iconColor: corner.isLeft
                ? Appearance.m3colors.m3onPrimaryContainer
                : Appearance.m3colors.m3onSecondaryContainer
            y: 2
            x: corner.isLeft
                ? (badge.shown ? 2 : -26)
                : (badge.shown ? parent.width - badge.width - 2 : parent.width + 4)
            rotation: badge.shown ? 0 : corner.isLeft ? -90 : 90
            opacity: badge.shown ? 1 : 0
            scale: badge.shown ? 1 : 0.82

            Behavior on x {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.microBounce
                }
            }
            Behavior on rotation {
                NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                SpringAnimation { spring: 4; damping: 0.6 }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            required property var modelData

            CornerWindow {
                targetScreen: modelData
                isLeft: true
            }
            CornerWindow {
                targetScreen: modelData
                isLeft: false
            }
        }
    }
}

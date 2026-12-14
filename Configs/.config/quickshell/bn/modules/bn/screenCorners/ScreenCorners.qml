// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * Invisible scroll regions at the top corners of every screen.
 * Left corner scrolls brightness, right corner scrolls volume.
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
        implicitHeight: Config.options.screenCorners.regionHeight

        mask: Region {
            item: scrollArea
        }

        MouseArea {
            id: scrollArea
            anchors.fill: parent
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

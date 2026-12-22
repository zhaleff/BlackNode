// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common

/**
 * Central design tokens. `m3colors` is filled at runtime by MaterialThemeLoader
 * from the Matugen palette; the values below are the dark fallback.
 */
Singleton {
    id: root

    function withAlpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    property QtObject m3colors: QtObject {
        property bool darkmode: true
        property color m3background: "#141313"
        property color m3onBackground: "#e6e1e1"
        property color m3surface: "#141313"
        property color m3onSurface: "#e6e1e1"
        property color m3surfaceVariant: "#49464a"
        property color m3onSurfaceVariant: "#cbc5ca"
        property color m3surfaceDim: "#141313"
        property color m3surfaceBright: "#3a3939"
        property color m3surfaceContainerLowest: "#0f0e0e"
        property color m3surfaceContainerLow: "#1c1b1c"
        property color m3surfaceContainer: "#201f20"
        property color m3surfaceContainerHigh: "#2b2a2a"
        property color m3surfaceContainerHighest: "#363435"
        property color m3primary: "#cbc4cb"
        property color m3onPrimary: "#322f34"
        property color m3primaryContainer: "#2d2a2f"
        property color m3onPrimaryContainer: "#bcb6bc"
        property color m3secondary: "#cac5c8"
        property color m3onSecondary: "#323032"
        property color m3secondaryContainer: "#4d4b4d"
        property color m3onSecondaryContainer: "#ece6e9"
        property color m3tertiary: "#d1c3c6"
        property color m3onTertiary: "#372e30"
        property color m3tertiaryContainer: "#31292b"
        property color m3onTertiaryContainer: "#c1b4b7"
        property color m3error: "#ffb4ab"
        property color m3onError: "#690005"
        property color m3errorContainer: "#93000a"
        property color m3onErrorContainer: "#ffdad6"
        property color m3outline: "#948f94"
        property color m3outlineVariant: "#49464a"
        property color m3shadow: "#000000"
        property color m3scrim: "#000000"
        property color m3inverseSurface: "#e6e1e1"
        property color m3inverseOnSurface: "#313030"
        property color m3inversePrimary: "#615d63"
        property color m3surfaceTint: "#cbc4cb"
    }

    property QtObject colors: QtObject {
        property color colLayer0: root.m3colors.m3background
        property color colOnLayer0: root.m3colors.m3onBackground
        property color colPrimary: root.m3colors.m3primary
        property color colPrimaryContainer: root.m3colors.m3primaryContainer
        property color colOnPrimaryContainer: root.m3colors.m3onPrimaryContainer
        property color colSurface: root.m3colors.m3surface
        property color colOnSurface: root.m3colors.m3onSurface
        property color colSurfaceContainerHighest: root.m3colors.m3surfaceContainerHighest
        property color colOnSurfaceVariant: root.m3colors.m3onSurfaceVariant
        property color colSecondaryContainer: root.m3colors.m3secondaryContainer
        property color colOnSecondaryContainer: root.m3colors.m3onSecondaryContainer
        property color colSubtext: root.m3colors.m3outline
        property color colError: root.m3colors.m3error
        property color colOnError: root.m3colors.m3onError
        property color colOutlineVariant: root.m3colors.m3outlineVariant
        property color colShadow: Qt.rgba(root.m3colors.m3shadow.r, root.m3colors.m3shadow.g, root.m3colors.m3shadow.b, 0.6)
    }

    property QtObject rounding: QtObject {
        property int normal: 17
        property int full: 9999
    }

    property QtObject font: QtObject {
        property QtObject family: QtObject {
            property string main: Config.options.appearance.fonts.main
            property string numbers: Config.options.appearance.fonts.numbers
            property string iconMaterial: "Material Symbols Rounded"
        }
        property QtObject variableAxes: QtObject {
            property var main: ({
                "wght": 450
            })
        }
        property QtObject pixelSize: QtObject {
            property int smaller: 12
            property int small: 15
            property int hugeass: 23
        }
    }

    property QtObject sizes: QtObject {
        property real osdWidth: 180
        property real elevationMargin: 10
        property real barHeight: 40
        property real hyprlandGapsOut: 5
    }

    property QtObject animationCurves: QtObject {
        // Mirrors the Hyprland curves in ~/.config/hypr/animations/vertical.lua
        readonly property list<real> snappy: [0.30, 0.00, 0.00, 1.00]
        readonly property list<real> microBounce: [0.15, 0.85, 0.20, 1.04]
        readonly property list<real> expressiveEffects: [0.34, 0.80, 0.34, 1.00, 1, 1]
        readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property list<real> emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
    }

    property QtObject animation: QtObject {
        property QtObject elementMoveEnter: QtObject {
            property int duration: 400
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: root.animationCurves.emphasizedDecel
            property Component numberAnimation: Component {
                NumberAnimation {
                    alwaysRunToEnd: true
                    duration: root.animation.elementMoveEnter.duration
                    easing.type: root.animation.elementMoveEnter.type
                    easing.bezierCurve: root.animation.elementMoveEnter.bezierCurve
                }
            }
        }
        property QtObject elementMoveFast: QtObject {
            property int duration: 200
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: root.animationCurves.expressiveEffects
            property Component numberAnimation: Component {
                NumberAnimation {
                    alwaysRunToEnd: true
                    duration: root.animation.elementMoveFast.duration
                    easing.type: root.animation.elementMoveFast.type
                    easing.bezierCurve: root.animation.elementMoveFast.bezierCurve
                }
            }
        }
    }
}

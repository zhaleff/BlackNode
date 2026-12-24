import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string variant: "standard"
    property real iconSize: 20
    property real iconRotation: 0
    // Optional per-corner shape for connected M3E button groups (-1 = pill).
    property real cornerTopLeft: -1
    property real cornerTopRight: -1
    property real cornerBottomLeft: -1
    property real cornerBottomRight: -1
    // Optional foreground override; transparent keeps the variant color.
    property color foregroundColor: "transparent"
    signal clicked()

    readonly property bool hovered: buttonHover.hovered
    readonly property color foreground: {
        if (root.foregroundColor.a > 0) return root.foregroundColor;
        if (root.variant === "filledTertiary") return Appearance.m3colors.m3onTertiary;
        if (root.variant === "filled") return Appearance.m3colors.m3onPrimary;
        if (root.variant === "tertiary") return Appearance.m3colors.m3onTertiaryContainer;
        if (root.variant === "tonal") return Appearance.m3colors.m3onSecondaryContainer;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property color containerColor: {
        if (root.variant === "filled") return Appearance.m3colors.m3primary;
        if (root.variant === "filledTertiary") return Appearance.m3colors.m3tertiary;
        if (root.variant === "tertiary") return Appearance.m3colors.m3tertiaryContainer;
        if (root.variant === "tonal") return Appearance.m3colors.m3secondaryContainer;
        if (root.variant === "surface") return Appearance.m3colors.m3surfaceContainerHigh;
        return "transparent";
    }
    readonly property color outlineColor: {
        if (root.variant !== "outlined") return "transparent";
        const color = Appearance.m3colors.m3outline;
        return Qt.rgba(color.r, color.g, color.b, 0.7);
    }

    implicitWidth: 40
    implicitHeight: 40
    radius: width / 2
    topLeftRadius: root.cornerTopLeft >= 0 ? root.cornerTopLeft : root.radius
    topRightRadius: root.cornerTopRight >= 0 ? root.cornerTopRight : root.radius
    bottomLeftRadius: root.cornerBottomLeft >= 0 ? root.cornerBottomLeft : root.radius
    bottomRightRadius: root.cornerBottomRight >= 0 ? root.cornerBottomRight : root.radius
    color: root.containerColor
    border.width: root.variant === "outlined" ? 1 : 0
    border.color: root.outlineColor
    opacity: root.enabled ? 1 : 0.38
    scale: buttonMouse.pressed && root.enabled ? 0.94 : 1

    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Behavior on color {
        ColorAnimation { duration: 240 }
    }

    Behavior on scale {
        NumberAnimation { duration: 100 }
    }
    Behavior on iconRotation {
        NumberAnimation {
            duration: 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.microBounce
        }
    }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: parent.topLeftRadius
        topRightRadius: parent.topRightRadius
        bottomLeftRadius: parent.bottomLeftRadius
        bottomRightRadius: parent.bottomRightRadius
        color: root.foreground
        opacity: root.enabled
            ? buttonMouse.pressed
                ? 0.1
                : root.hovered
                    ? 0.08
                    : 0
            : 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.icon
        iconSize: root.iconSize
        rotation: root.iconRotation
        color: root.foreground

        Behavior on color {
            ColorAnimation { duration: 240 }
        }
    }

    HoverHandler {
        id: buttonHover
        enabled: root.enabled
    }

    MouseArea {
        id: buttonMouse
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}

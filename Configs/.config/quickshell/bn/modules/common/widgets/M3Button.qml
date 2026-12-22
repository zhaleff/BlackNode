import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// M3E button: filled / tonal / text / outlined, optional icon.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property string variant: "filled"
    property bool destructive: false
    property int buttonHeight: 40
    property int iconSize: 18
    property int labelSize: 13

    signal clicked()

    implicitHeight: buttonHeight
    implicitWidth: buttonRow.implicitWidth + (root.variant === "text" ? 24 : 32)
    radius: height / 2
    opacity: root.enabled ? 1 : 0.38
    scale: buttonMouse.pressed && root.enabled ? 0.96 : 1

    readonly property color foreground: {
        if (root.variant === "filled")
            return root.destructive ? Appearance.m3colors.m3onError : Appearance.m3colors.m3onPrimary;
        if (root.variant === "tonal")
            return root.destructive ? Appearance.m3colors.m3onErrorContainer : Appearance.m3colors.m3onSecondaryContainer;
        if (root.variant === "outlined")
            return root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3primary;
        return root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3primary;
    }
    readonly property color containerColor: {
        if (root.variant === "filled")
            return root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3primary;
        if (root.variant === "tonal")
            return root.destructive ? Appearance.m3colors.m3errorContainer : Appearance.m3colors.m3secondaryContainer;
        return "transparent";
    }

    color: root.containerColor
    border.width: root.variant === "outlined" ? 1 : 0
    border.color: Appearance.withAlpha(root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3outline, 0.7)

    Behavior on scale {
        NumberAnimation { duration: 100 }
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.foreground
        opacity: root.enabled
            ? buttonMouse.pressed ? 0.12 : buttonHover.hovered ? 0.08 : 0
            : 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    Row {
        id: buttonRow
        anchors.centerIn: parent
        spacing: 6

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon.length > 0
            text: root.icon
            iconSize: root.iconSize
            color: root.foreground
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label.length > 0
            text: root.label
            font.pixelSize: root.labelSize
            font.weight: 600
            color: root.foreground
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

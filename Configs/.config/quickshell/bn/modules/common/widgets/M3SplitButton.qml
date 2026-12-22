import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls

// M3E split button: two 40dp segments separated by a 2dp gap.
// Outer corners are 20dp; inner corners morph 4dp -> 10dp on hover/press.
Item {
    id: root

    property string text: ""
    property string icon: ""
    property string variant: "tonal"
    property bool destructive: false
    property bool primaryEnabled: true
    property var menuItems: []
    signal clicked()
    signal actionTriggered(string action)

    readonly property color foreground: {
        if (root.variant === "filled")
            return root.destructive ? Appearance.m3colors.m3onError : Appearance.m3colors.m3onPrimary;
        if (root.variant === "tonal")
            return root.destructive ? Appearance.m3colors.m3onErrorContainer : Appearance.m3colors.m3onSecondaryContainer;
        return root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3primary;
    }
    readonly property color containerColor: {
        if (root.variant === "filled")
            return root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3primary;
        if (root.variant === "tonal")
            return root.destructive ? Appearance.m3colors.m3errorContainer : Appearance.m3colors.m3secondaryContainer;
        return Appearance.m3colors.m3surfaceContainerHigh;
    }
    readonly property color outlineColor: {
        if (root.variant !== "outlined") return "transparent";
        const color = root.destructive ? Appearance.m3colors.m3error : Appearance.m3colors.m3outline;
        return Qt.rgba(color.r, color.g, color.b, 0.7);
    }
    readonly property bool hovered: primaryHover.hovered || trailingHover.hovered
    readonly property bool pressed: primaryMouse.pressed || trailingMouse.pressed
    property real innerRadius: root.hovered || root.pressed ? 10 : 4

    implicitHeight: 40
    implicitWidth: segments.implicitWidth
    opacity: root.enabled ? 1 : 0.38
    scale: root.pressed && root.enabled ? 0.97 : 1

    Behavior on scale {
        NumberAnimation { duration: 100 }
    }
    Behavior on innerRadius {
        NumberAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    Row {
        id: segments
        spacing: 2

        Rectangle {
            id: primarySegment
            height: 40
            width: primaryContent.implicitWidth + 16 + 12
            color: root.containerColor
            topLeftRadius: 20
            bottomLeftRadius: 20
            topRightRadius: root.innerRadius
            bottomRightRadius: root.innerRadius
            border.width: root.variant === "outlined" ? 1 : 0
            border.color: root.outlineColor
            opacity: root.primaryEnabled ? 1 : 0.4

            Rectangle {
                anchors.fill: parent
                topLeftRadius: parent.topLeftRadius
                bottomLeftRadius: parent.bottomLeftRadius
                topRightRadius: parent.topRightRadius
                bottomRightRadius: parent.bottomRightRadius
                color: root.foreground
                opacity: root.enabled && root.primaryEnabled
                    ? primaryMouse.pressed ? 0.12 : primaryHover.hovered ? 0.08 : 0
                    : 0

                Behavior on opacity {
                    NumberAnimation { duration: 120 }
                }
            }

            Row {
                id: primaryContent
                anchors {
                    left: parent.left
                    leftMargin: 16
                    right: parent.right
                    rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                spacing: 8

                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.icon.length > 0
                    text: root.icon
                    iconSize: 18
                    color: root.foreground
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.text.length > 0
                    text: root.text
                    font.pixelSize: 14
                    font.weight: 600
                    color: root.foreground
                }
            }

            HoverHandler {
                id: primaryHover
                enabled: root.enabled && root.primaryEnabled
            }

            MouseArea {
                id: primaryMouse
                anchors.fill: parent
                enabled: root.enabled && root.primaryEnabled
                cursorShape: root.enabled && root.primaryEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.clicked()
            }

            Accessible.role: Accessible.Button
            Accessible.name: root.text
        }

        Rectangle {
            id: trailingSegment
            width: 40
            height: 40
            color: root.containerColor
            topLeftRadius: root.innerRadius
            bottomLeftRadius: root.innerRadius
            topRightRadius: 20
            bottomRightRadius: 20
            border.width: root.variant === "outlined" ? 1 : 0
            border.color: root.outlineColor

            Rectangle {
                anchors.fill: parent
                topLeftRadius: parent.topLeftRadius
                bottomLeftRadius: parent.bottomLeftRadius
                topRightRadius: parent.topRightRadius
                bottomRightRadius: parent.bottomRightRadius
                color: root.foreground
                opacity: root.enabled
                    ? trailingMouse.pressed ? 0.12 : trailingHover.hovered ? 0.08 : 0
                    : 0

                Behavior on opacity {
                    NumberAnimation { duration: 120 }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: "expand_more"
                iconSize: 18
                color: root.foreground
                rotation: menu.opened ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.microBounce
                    }
                }
            }

            HoverHandler {
                id: trailingHover
                enabled: root.enabled
            }

            MouseArea {
                id: trailingMouse
                anchors.fill: parent
                enabled: root.enabled
                cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: menu.opened ? menu.close() : menu.open()
            }

            Accessible.role: Accessible.Button
            Accessible.name: "More actions"
        }
    }

    Popup {
        id: menu
        parent: root
        x: root.width - width
        y: root.height + 6
        width: 204
        padding: 6
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            color: Appearance.m3colors.m3surfaceContainerHighest
            radius: 16
            border.width: 1
            border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.65)
        }

        contentItem: Column {
            spacing: 2

            Repeater {
                model: root.menuItems

                delegate: Rectangle {
                    id: menuRow
                    required property var modelData

                    readonly property color itemColor: menuRow.modelData.destructive
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3onSurface

                    width: menu.availableWidth
                    height: 40
                    radius: 10
                    color: menuMouse.pressed
                        ? Qt.rgba(itemColor.r, itemColor.g, itemColor.b, 0.12)
                        : menuHover.hovered
                            ? Qt.rgba(itemColor.r, itemColor.g, itemColor.b, 0.08)
                            : "transparent"

                    Row {
                        anchors {
                            left: parent.left
                            leftMargin: 12
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: 10

                        MaterialSymbol {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: (menuRow.modelData.icon ?? "").length > 0
                            text: menuRow.modelData.icon ?? ""
                            iconSize: 18
                            color: menuRow.itemColor
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: menuRow.modelData.text ?? ""
                            font.pixelSize: 13
                            font.weight: 500
                            color: menuRow.itemColor
                        }
                    }

                    HoverHandler {
                        id: menuHover
                    }

                    MouseArea {
                        id: menuMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            menu.close();
                            root.actionTriggered(menuRow.modelData.action ?? "");
                        }
                    }

                    Accessible.role: Accessible.MenuItem
                    Accessible.name: menuRow.modelData.text ?? ""
                }
            }
        }
    }
}

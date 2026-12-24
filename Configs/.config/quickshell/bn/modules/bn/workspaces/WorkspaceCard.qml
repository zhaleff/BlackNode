import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Wayland

/**
 * One workspace tile. The thumbnail is the workspace's focused window
 * stretched to cover the preview area (cropped, never letterboxed); the
 * workspace label and state live in a footer inside the card.
 */
ClippingRectangle {
    id: root

    required property int workspaceId
    property bool selected: false

    readonly property bool active: Hyprland.focusedWorkspace?.id === root.workspaceId
    readonly property var windowList: {
        const all = Hyprland.toplevels.values ?? [];
        return all
            .filter(toplevel => toplevel.workspace?.id === root.workspaceId)
            .sort((a, b) => Number(b.activated) - Number(a.activated));
    }
    readonly property var previewWindow: root.windowList.length > 0 ? root.windowList[0] : null

    signal activated()

    radius: 22
    color: Appearance.m3colors.m3surfaceContainerHigh
    border.width: root.active || root.selected ? 2 : 1
    border.color: root.active || root.selected
        ? Appearance.m3colors.m3primary
        : Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.45)

    Behavior on border.width {
        NumberAnimation { duration: 140 }
    }
    Behavior on border.color {
        ColorAnimation { duration: 160 }
    }

    Item {
        id: previewArea
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: footer.top
        }
        clip: true

        Item {
            id: preview
            anchors.centerIn: parent
            visible: root.previewWindow !== null && root.previewWindow.wayland !== null

            readonly property real sourceWidth: {
                const size = root.previewWindow?.lastIpcObject?.size;
                return Array.isArray(size) && size[0] > 0 ? size[0] : 1280;
            }
            readonly property real sourceHeight: {
                const size = root.previewWindow?.lastIpcObject?.size;
                return Array.isArray(size) && size[1] > 0 ? size[1] : 720;
            }
            readonly property real coverScale: Math.max(previewArea.width / sourceWidth, previewArea.height / sourceHeight)

            width: sourceWidth * coverScale
            height: sourceHeight * coverScale

            Rectangle {
                anchors.fill: parent
                color: Appearance.m3colors.m3surfaceContainerHighest
            }

            ScreencopyView {
                anchors.fill: parent
                captureSource: root.previewWindow?.wayland ?? null
                live: root.selected || root.active
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            visible: root.previewWindow === null
            spacing: 4

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "desktop_windows"
                iconSize: 38
                color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.5)
            }
        }

        StyledText {
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 8
                rightMargin: 14
            }
            visible: root.previewWindow === null
            text: String(root.workspaceId)
            font.pixelSize: 52
            font.weight: 800
            color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.16)
        }
    }

    Rectangle {
        id: footer
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: 40
        color: root.active
            ? Appearance.m3colors.m3secondaryContainer
            : Appearance.m3colors.m3surfaceContainer
        border.width: 0

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 14
                rightMargin: 14
            }
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: `Workspace ${root.workspaceId}`
                font.pixelSize: 13
                font.weight: 600
                elide: Text.ElideRight
                color: root.active
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurface
            }

            StyledText {
                text: root.active
                    ? "Active"
                    : root.windowList.length > 0
                        ? `${root.windowList.length} window${root.windowList.length === 1 ? "" : "s"}`
                        : "Empty"
                font.pixelSize: 11
                font.weight: root.active ? 700 : 500
                color: root.active
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurfaceVariant
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}

import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

/**
 * Workspace overview: ten adaptive cards, wider than tall, each showing a
 * cropped live thumbnail of its workspace. Click or Enter moves to it.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool touched: false

    readonly property int workspaceCount: 10
    readonly property var workspaces: Array.from({ length: root.workspaceCount }, (_, index) => index + 1)
    readonly property int activeWorkspaceId: Hyprland.focusedWorkspace?.id ?? 0
    readonly property int openWindowCount: (Hyprland.toplevels.values ?? []).length
    readonly property real panelWidth: Math.min((root.screen?.width ?? 1366) - 32, 1320)
    readonly property real contentWidth: root.panelWidth - 40
    readonly property int columns: Math.max(2, Math.min(5, Math.floor(root.contentWidth / 214)))
    readonly property int rows: Math.ceil(root.workspaceCount / root.columns)
    readonly property real cellWidth: root.contentWidth / root.columns
    readonly property real cellHeight: root.cellWidth * 0.66
    readonly property real gridHeight: root.rows * root.cellHeight

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function activateWorkspace(id) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
        root.requestClose();
    }

    PanelNavigation {
        id: navigation
        list: grid
        columns: root.columns
        onActivated: index => root.activateWorkspace(index + 1)
        onCloseRequested: root.requestClose()
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:workspaces"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onCompleted: readyTimer.start()

    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            if (!root.touched && root.activeWorkspaceId >= 1 && root.activeWorkspaceId <= root.workspaceCount)
                navigation.selectedIndex = root.activeWorkspaceId - 1;
        }
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            navigation.selectedIndex = Math.max(0, Math.min(root.workspaceCount - 1, root.activeWorkspaceId - 1));
            keyCatcher.forceActiveFocus();
        }
    }

    PanelSurface {
        anchors.fill: parent
        centerVertically: false
        topOffset: 56
        surfaceWidth: root.panelWidth
        surfaceHeight: Math.min((root.screen?.height ?? 768) - 80, 20 + root.gridHeight + 20)
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 0

            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.preferredHeight: root.gridHeight
                clip: true
                interactive: false
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: width / root.columns
                cellHeight: cellWidth * 0.66
                model: root.workspaces

                delegate: Item {
                    id: tile
                    required property int index
                    required property var modelData

                    width: grid.cellWidth
                    height: grid.cellHeight

                    WorkspaceCard {
                        anchors.fill: parent
                        anchors.margins: 6
                        workspaceId: tile.modelData
                        selected: tile.index === navigation.selectedIndex
                        onActivated: {
                            navigation.select(tile.index);
                            root.activateWorkspace(tile.modelData);
                        }
                    }
                }
            }
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (navigation.handleKey(event)) {
                root.touched = true;
                event.accepted = true;
            }
        }
    }
}

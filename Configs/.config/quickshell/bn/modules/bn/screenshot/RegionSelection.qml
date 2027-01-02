// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: root
    visible: false
    color: "transparent"
    WlrLayershell.namespace: "quickshell:screenshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    enum SnipAction { Copy, Edit, Lens }
    enum SelectionMode { Region, Window }

    property var action: RegionSelection.SnipAction.Copy
    property var selectionMode: RegionSelection.SelectionMode.Region
    property string screenshotDir: "/tmp/blacknode/screenshots"
    signal dismiss()
    signal modeRequested(var mode)
    signal captureOutputRequested()
    signal captureAllRequested()

    property color overlayColor: Qt.rgba(0, 0, 0, 0.55)
    property color selectionBorderColor: Appearance.colors.colPrimary
    property color windowBorderColor: Appearance.colors.colPrimary
    property real targetRegionOpacity: 0.5

    property var windowList: []

    readonly property var windows: [...root.windowList].sort((a, b) => {
        if (a.floating === b.floating) return 0;
        return a.floating ? -1 : 1;
    })
    readonly property HyprlandMonitor hyprlandMonitor: Hyprland.monitorFor(screen)
    readonly property real monitorScale: hyprlandMonitor?.scale ?? 1
    readonly property real monitorOffsetX: hyprlandMonitor?.x ?? 0
    readonly property real monitorOffsetY: hyprlandMonitor?.y ?? 0
    property int activeWorkspaceId: hyprlandMonitor?.activeWorkspace?.id ?? 0
    property string screenshotPath: `${root.screenshotDir}/.image-${screen.name}.png`
    property bool preparationDone: false
    property bool actionDispatched: false
    readonly property bool showControls: root.action !== RegionSelection.SnipAction.Lens
    property bool captured: false
    property bool lensPromptOpen: false
    property bool lensReady: false
    property string lensQuery: ""

    readonly property var windowRegions: root.windows
        .filter(w => w.workspace?.id === root.activeWorkspaceId)
        .map(window => {
            return {
                at: [window.at[0] - root.monitorOffsetX, window.at[1] - root.monitorOffsetY],
                size: [window.size[0], window.size[1]],
                class: window.class,
                title: window.title
            };
        })

    property int windowRounding: 8
    property real targetedRegionX: -1
    property real targetedRegionY: -1
    property real targetedRegionWidth: 0
    property real targetedRegionHeight: 0

    property real dragStartX: 0
    property real dragStartY: 0
    property real draggingX: 0
    property real draggingY: 0
    property bool dragging: false
    property var mouseButton: null

    property real regionWidth: Math.abs(draggingX - dragStartX)
    property real regionHeight: Math.abs(draggingY - dragStartY)
    property real regionX: Math.min(dragStartX, draggingX)
    property real regionY: Math.min(dragStartY, draggingY)

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function timestamp() {
        const pad = (value, length = 2) => String(value).padStart(length, "0");
        const now = new Date();
        return `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`
            + `_${pad(now.getHours())}.${pad(now.getMinutes())}.${pad(now.getSeconds())}-${pad(now.getMilliseconds(), 3)}`;
    }

    function cleanupTemp() {
        if (root.screenshotPath) {
            Quickshell.execDetached(["rm", "-f", root.screenshotPath]);
        }
    }

    function cancel() {
        root.lensPromptOpen = false;
        if (!root.actionDispatched) root.cleanupTemp();
        root.dismiss();
    }

    function submitLens() {
        if (!root.lensPromptOpen) return;
        root.lensPromptOpen = false;
        root.lensReady = true;
        root.snip();
    }

    function requestMode(mode) {
        if (root.selectionMode !== mode) root.modeRequested(mode);
    }

    function captureFullscreen() {
        root.dragStartX = 0;
        root.dragStartY = 0;
        root.draggingX = root.screen.width;
        root.draggingY = root.screen.height;
        root.dragging = false;
        root.mouseButton = Qt.LeftButton;
        root.snip();
    }

    function targetedRegionValid() {
        return root.targetedRegionX >= 0 && root.targetedRegionY >= 0;
    }

    function setRegionToTargeted() {
        const padding = 5;
        root.dragStartX = root.targetedRegionX - padding;
        root.dragStartY = root.targetedRegionY - padding;
        root.draggingX = root.targetedRegionX + root.targetedRegionWidth + padding;
        root.draggingY = root.targetedRegionY + root.targetedRegionHeight + padding;
    }

    function updateTargetedRegion(x, y) {
        const clickedWindow = root.windowRegions.find(region => {
            return region.at[0] <= x && x <= region.at[0] + region.size[0]
                && region.at[1] <= y && y <= region.at[1] + region.size[1];
        });
        if (clickedWindow) {
            root.targetedRegionX = clickedWindow.at[0];
            root.targetedRegionY = clickedWindow.at[1];
            root.targetedRegionWidth = clickedWindow.size[0];
            root.targetedRegionHeight = clickedWindow.size[1];
            return;
        }
        root.targetedRegionX = -1;
        root.targetedRegionY = -1;
        root.targetedRegionWidth = 0;
        root.targetedRegionHeight = 0;
    }

    function snip() {
        if (root.regionWidth <= 0 || root.regionHeight <= 0) {
            root.cancel();
            return;
        }

        root.regionX = Math.max(0, Math.min(root.regionX, root.screen.width - root.regionWidth));
        root.regionY = Math.max(0, Math.min(root.regionY, root.screen.height - root.regionHeight));
        root.regionWidth = Math.max(0, Math.min(root.regionWidth, root.screen.width - root.regionX));
        root.regionHeight = Math.max(0, Math.min(root.regionHeight, root.screen.height - root.regionY));
        if (root.regionWidth <= 0 || root.regionHeight <= 0) {
            root.cancel();
            return;
        }

        if (root.action === RegionSelection.SnipAction.Lens && !root.lensReady) {
            root.lensPromptOpen = true;
            Qt.callLater(() => lensInput.forceFocus());
            return;
        }

        if (root.action === RegionSelection.SnipAction.Copy) {
            root.action = root.mouseButton === Qt.RightButton
                ? RegionSelection.SnipAction.Edit
                : RegionSelection.SnipAction.Copy;
        }

        const rx = Math.round(root.regionX * root.monitorScale);
        const ry = Math.round(root.regionY * root.monitorScale);
        const rw = Math.round(root.regionWidth * root.monitorScale);
        const rh = Math.round(root.regionHeight * root.monitorScale);
        const dir = root.screenshotDir;
        const source = root.screenshotPath;
        const stamp = root.timestamp();
        const saveDir = root.shellQuote(dir);
        const cropBase = `magick ${root.shellQuote(source)} -crop ${rw}x${rh}+${rx}+${ry} +repage`;
        const outPath = `${dir}/screenshot-${stamp}.png`;
        const outQuoted = root.shellQuote(outPath);
        let command;

        if (root.action === RegionSelection.SnipAction.Edit) {
            const cropPath = `${dir}/.crop-${stamp}.png`;
            command = `mkdir -p ${saveDir} && ${cropBase} ${root.shellQuote(cropPath)}`
                + ` && satty --filename ${root.shellQuote(cropPath)}`
                + ` --output-filename ${outQuoted} --copy-command wl-copy --early-exit all;`
                + ` rc=$?; rm -f ${root.shellQuote(cropPath)} ${root.shellQuote(source)}; exit $rc`;
        } else if (root.action === RegionSelection.SnipAction.Lens) {
            const cropPath = `${dir}/.lens-${stamp}.png`;
            const lensScript = `${Quickshell.env("HOME")}/.local/bin/blacknode/lens-search.sh`;
            command = `mkdir -p ${saveDir} && ${cropBase} ${root.shellQuote(cropPath)}`
                + ` && bash ${root.shellQuote(lensScript)} ${root.shellQuote(cropPath)} ${root.shellQuote(root.lensQuery.trim())};`
                + ` rc=$?; rm -f ${root.shellQuote(cropPath)} ${root.shellQuote(source)}; exit $rc`;
        } else {
            command = `mkdir -p ${saveDir} && out=${outQuoted} && ${cropBase} "$out"`
                + ` && wl-copy < "$out"; rc=$?; rm -f ${root.shellQuote(source)}; exit $rc`;
        }

        root.actionDispatched = true;
        Quickshell.execDetached(["bash", "-c", command]);
        root.confirmCapture();
    }

    function confirmCapture() {
        root.captured = true;
        confirmTimer.restart();
    }

    Timer {
        id: confirmTimer
        interval: 240
        onTriggered: {
            root.captured = false;
            root.dismiss();
        }
    }

    onPreparationDoneChanged: {
        if (preparationDone) root.visible = true;
    }
    onVisibleChanged: {
        if (visible) mouseArea.forceActiveFocus();
    }
    Component.onDestruction: {
        if (!root.actionDispatched) root.cleanupTemp();
    }

    Process {
        id: captureProc
        running: true
        command: ["bash", "-c", `mkdir -p ${root.shellQuote(root.screenshotDir)} && grim -o ${root.shellQuote(root.screen.name)} ${root.shellQuote(root.screenshotPath)}`]
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) root.preparationDone = true;
            else root.cancel();
        }
    }

    Process {
        id: getRounding
        running: true
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(this.text).int;
                    if (typeof value === "number" && value >= 0) root.windowRounding = value;
                } catch (e) {}
            }
        }
    }

    Process {
        id: getClients
        running: true
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windowList = JSON.parse(this.text);
                } catch (e) {
                    root.windowList = [];
                }
            }
        }
    }

    mask: Region {
        item: mouseArea
    }

    ScreencopyView {
        anchors.fill: parent
        live: false
        captureSource: root.screen
        visible: root.visible
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.lensPromptOpen
        onActivated: root.cancel()
    }

    Rectangle {
        id: lensPrompt
        z: 30
        visible: root.lensPromptOpen
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 24
        }
        width: Math.min(parent.width - 48, 560)
        implicitHeight: lensPromptRow.implicitHeight + 20
        radius: Appearance.rounding.normal + 7
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.4)

        RowLayout {
            id: lensPromptRow
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: 12
                rightMargin: 10
            }
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: "image_search"
                iconSize: 22
                color: Appearance.m3colors.m3primary
            }

            M3TextField {
                id: lensInput
                Layout.fillWidth: true
                label: "Search with Lens"
                placeholder: "Add text (optional)"
                text: root.lensQuery
                onTextChanged: root.lensQuery = text
                onAccepted: root.submitLens()
            }

            M3Button {
                Layout.alignment: Qt.AlignVCenter
                label: "Search"
                icon: "search"
                variant: "filled"
                buttonHeight: 40
                onClicked: root.submitLens()
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        enabled: !root.lensPromptOpen
        focus: root.visible && !root.lensPromptOpen

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Escape:
                root.cancel();
                event.accepted = true;
                break;
            case Qt.Key_1:
                root.requestMode(RegionSelection.SelectionMode.Region);
                event.accepted = true;
                break;
            case Qt.Key_2:
                root.requestMode(RegionSelection.SelectionMode.Window);
                event.accepted = true;
                break;
            case Qt.Key_3:
                root.captureFullscreen();
                event.accepted = true;
                break;
            case Qt.Key_4:
                root.captureAllRequested();
                event.accepted = true;
                break;
            }
        }

        onPressed: mouse => {
            root.mouseButton = mouse.button;
            root.updateTargetedRegion(mouse.x, mouse.y);
            root.dragStartX = mouse.x;
            root.dragStartY = mouse.y;
            root.draggingX = mouse.x;
            root.draggingY = mouse.y;
            root.dragging = root.selectionMode === RegionSelection.SelectionMode.Region;
        }
        onReleased: mouse => {
            if (root.selectionMode === RegionSelection.SelectionMode.Window) {
                root.updateTargetedRegion(mouse.x, mouse.y);
                if (!root.targetedRegionValid()) {
                    root.cancel();
                    return;
                }
                root.setRegionToTargeted();
                root.dragging = false;
                root.snip();
                return;
            }
            if (root.draggingX === root.dragStartX && root.draggingY === root.dragStartY) {
                if (!root.targetedRegionValid()) {
                    root.dragging = false;
                    root.cancel();
                    return;
                }
                root.setRegionToTargeted();
            }
            root.dragging = false;
            root.snip();
        }
        onPositionChanged: mouse => {
            root.updateTargetedRegion(mouse.x, mouse.y);
            if (!root.dragging) return;
            root.draggingX = mouse.x;
            root.draggingY = mouse.y;
        }
        onExited: {
            if (!root.dragging) root.updateTargetedRegion(-1, -1);
        }

        Loader {
            z: 2
            anchors.fill: parent
            active: root.selectionMode === RegionSelection.SelectionMode.Region
            sourceComponent: RectCornersSelectionDetails {
                regionX: root.regionX
                regionY: root.regionY
                regionWidth: root.regionWidth
                regionHeight: root.regionHeight
                mouseX: mouseArea.mouseX
                mouseY: mouseArea.mouseY
                color: root.selectionBorderColor
                overlayColor: root.overlayColor
            }
        }

        CursorGuide {
            z: 9999
            visible: root.visible
            x: root.dragging ? root.regionX + root.regionWidth : mouseArea.mouseX
            y: root.dragging ? root.regionY + root.regionHeight : mouseArea.mouseY
            action: root.action
            selectionMode: root.selectionMode
        }

        Repeater {
            model: root.visible ? root.windowRegions : []

            delegate: TargetRegion {
                z: 2
                required property var modelData
                clientDimensions: modelData
                targeted: root.targetedRegionX === modelData.at[0]
                    && root.targetedRegionY === modelData.at[1]
                    && root.targetedRegionWidth === modelData.size[0]
                    && root.targetedRegionHeight === modelData.size[1]
                opacity: targeted ? 1 : root.targetRegionOpacity
                borderColor: root.windowBorderColor
                fillColor: "transparent"
                text: modelData.title && modelData.title.length > 0 ? modelData.title : modelData.class
                cornerRadius: root.windowRounding
            }
        }

        ScreenshotBar {
            id: regionSelectionControls
            z: 10
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 20
            }
            shown: root.visible
            visible: root.showControls
            selectionMode: root.selectionMode
            onModeRequested: mode => root.requestMode(mode)
            onOutputRequested: root.captureFullscreen()
            onAllRequested: root.captureAllRequested()
        }

        Rectangle {
            visible: root.captured
            anchors.centerIn: parent
            width: 64
            height: 64
            radius: 32
            color: Appearance.m3colors.m3primary
            scale: root.captured ? 1 : 0.8

            Behavior on scale {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.microBounce
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: "check"
                iconSize: 32
                color: Appearance.m3colors.m3onPrimary
            }
        }
    }
}

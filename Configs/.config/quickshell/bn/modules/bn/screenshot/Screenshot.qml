// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: root
    property var action: RegionSelection.SnipAction.Copy
    property var selectionMode: RegionSelection.SelectionMode.Region

    function start() {
        root.action = RegionSelection.SnipAction.Copy;
        root.selectionMode = RegionSelection.SelectionMode.Region;
        GlobalStates.screenshotOpen = true;
    }

    function edit() {
        root.action = RegionSelection.SnipAction.Edit;
        root.selectionMode = RegionSelection.SelectionMode.Region;
        GlobalStates.screenshotOpen = true;
    }

    function lens() {
        root.action = RegionSelection.SnipAction.Lens;
        root.selectionMode = RegionSelection.SelectionMode.Region;
        GlobalStates.screenshotOpen = true;
    }

    function cancel() {
        GlobalStates.screenshotOpen = false;
    }

    function captureAll() {
        GlobalStates.screenshotOpen = false;
        allCaptureTimer.restart();
    }

    Timer {
        id: allCaptureTimer
        interval: 200
        onTriggered: {
            const dir = "/tmp/blacknode/screenshots";
            const out = `${dir}/screenshot-$(date +%Y-%m-%d_%H.%M.%S-%3N).png`;
            Quickshell.execDetached(["bash", "-c",
                `mkdir -p '${dir}' && out=\"${out}\" && grim \"$out\" && wl-copy < \"$out\"`]);
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Loader {
            id: regionSelectorLoader
            required property var modelData
            active: GlobalStates.screenshotOpen

            sourceComponent: RegionSelection {
                screen: regionSelectorLoader.modelData
                action: root.action
                selectionMode: root.selectionMode
                onDismiss: GlobalStates.screenshotOpen = false
                onModeRequested: mode => root.selectionMode = mode
                onCaptureAllRequested: root.captureAll()
            }
        }
    }

    IpcHandler {
        target: "screenshot"

        function region(): void {
            root.start();
        }

        function screenshot(): void {
            root.start();
        }

        function edit(): void {
            root.edit();
        }

        function lens(): void {
            root.lens();
        }

        function cancel(): void {
            root.cancel();
        }
    }

    GlobalShortcut {
        name: "screenshotRegion"
        description: "Capture a screen region"
        onPressed: root.start()
    }
}

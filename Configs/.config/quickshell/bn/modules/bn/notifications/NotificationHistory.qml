// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.bn.notifications
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    property bool open: false
    property bool pendingOpen: false
    property var items: []
    property real bootEpoch: 0

    readonly property var focusedScreen: Quickshell.screens.find(
        screen => screen.name === Hyprland.focusedMonitor?.name
    ) ?? Quickshell.screens[0]

    function show() {
        if (root.open || root.pendingOpen) return;
        root.pendingOpen = true;
        historyProcess.running = true;
    }

    function toggle() {
        if (root.open) {
            root.close();
            return;
        }
        if (root.pendingOpen) {
            root.pendingOpen = false;
            return;
        }
        root.show();
    }

    function close() {
        root.pendingOpen = false;
        if (panelLoader.item) panelLoader.item.requestClose();
        else root.open = false;
    }

    function clear() {
        root.items = [];
        Quickshell.execDetached(["dunstctl", "history-clear"]);
    }

    function remove(id) {
        root.items = root.items.filter(item => item.id !== id);
        Quickshell.execDetached(["dunstctl", "history-rm", String(id)]);
    }

    function applyHistory(raw) {
        try {
            const notifications = JSON.parse(raw)?.data?.[0] ?? [];
            root.items = notifications.map(notification => ({
                id: notification.id?.data ?? 0,
                appname: notification.appname?.data ?? "",
                summary: notification.summary?.data ?? "",
                body: notification.body?.data ?? "",
                urgency: (notification.urgency?.data ?? "NORMAL").toString(),
                icon: notification.icon_path?.data ?? "",
                timestamp: notification.timestamp?.data ?? 0
            }));
        } catch (error) {
            root.items = [];
        }
    }

    Component.onCompleted: uptimeProcess.running = true

    Process {
        id: historyProcess
        command: ["dunstctl", "history"]
        stdout: StdioCollector {
            id: historyOutput
        }
        onExited: {
            root.applyHistory(historyOutput.text);
            if (root.pendingOpen) {
                root.pendingOpen = false;
                root.open = true;
            }
        }
    }

    Process {
        id: uptimeProcess
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            id: uptimeOutput
        }
        onExited: {
            const uptime = parseFloat(uptimeOutput.text.trim().split(/\s+/)[0]);
            if (isFinite(uptime) && uptime > 0) root.bootEpoch = Date.now() / 1000 - uptime;
        }
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: NotificationHistoryPanel {
            screen: root.focusedScreen
            items: root.items
            bootEpoch: root.bootEpoch
            onCloseFinished: root.open = false
            onRemoveRequested: id => root.remove(id)
            onClearRequested: root.clear()
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }
    }
}

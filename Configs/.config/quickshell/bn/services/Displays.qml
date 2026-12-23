pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Hyprland monitor state through hyprctl. Read once when a panel opens and
 * after each change; no polling timer.
 */
Singleton {
    id: root

    property var monitors: []
    property string error: ""

    readonly property int activeCount: root.monitors.filter(monitor => !monitor.disabled).length

    function refresh() {
        if (!listProc.running) listProc.running = true;
    }

    function modeText(monitor) {
        if (monitor.disabled) return "Disconnected";
        return `${monitor.width}×${monitor.height} @ ${Math.round(monitor.refreshRate)}Hz`;
    }

    function scaleText(monitor) {
        return `${Math.round((monitor.scale ?? 1) * 100)}%`;
    }

    function rotationText(monitor) {
        const rotation = (monitor.transform ?? 0) % 4;
        return `${rotation * 90}°`;
    }

    function modes(monitor) {
        const parsed = [];
        for (const raw of (monitor.availableModes ?? [])) {
            const match = String(raw).match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
            if (!match) continue;
            parsed.push({
                mode: `${match[1]}x${match[2]}@${match[3]}`,
                width: parseInt(match[1]),
                height: parseInt(match[2]),
                refresh: parseFloat(match[3]),
                label: `${match[1]}×${match[2]} @ ${Math.round(parseFloat(match[3]))}Hz`
            });
        }
        parsed.sort((a, b) => (b.width * b.height - a.width * a.height) || (b.refresh - a.refresh));
        return parsed;
    }

    function currentMode(monitor) {
        return `${monitor.width}x${monitor.height}@${Number(monitor.refreshRate).toFixed(2)}`;
    }

    function _apply(spec) {
        applyProc.command = ["hyprctl", "keyword", "monitor", spec];
        applyProc.running = true;
    }

    function applyMode(monitor, mode) {
        if (monitor.disabled) return;
        root._apply(`${monitor.name},${mode},${monitor.x}x${monitor.y},${monitor.scale}`);
    }

    function applyScale(monitor, scale) {
        if (monitor.disabled) return;
        root._apply(`${monitor.name},${root.currentMode(monitor)},${monitor.x}x${monitor.y},${scale}`);
    }

    function applyTransform(monitor, transform) {
        if (monitor.disabled) return;
        root._apply(`${monitor.name},${root.currentMode(monitor)},${monitor.x}x${monitor.y},${monitor.scale},${transform}`);
    }

    function connect(monitor) {
        root._apply(`${monitor.name},preferred,auto,auto`);
    }

    function disconnect(monitor) {
        if (root.activeCount <= 1) return;
        root._apply(`${monitor.name},disable`);
    }

    function openConfig() {
        Quickshell.execDetached(["kitty", "nvim", `${Directories.home}/.config/hypr/settings/monitor.lua`]);
    }

    function maxQuality(monitor) {
        const list = root.modes(monitor);
        if (list.length === 0) return;
        root.applyMode(monitor, list[0].mode);
    }

    Process {
        id: listProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text);
                    root.error = "";
                } catch (error) {
                    root.monitors = [];
                    root.error = "Could not read monitor state";
                }
            }
        }
    }

    Process {
        id: applyProc
        onExited: root.refresh()
    }
}

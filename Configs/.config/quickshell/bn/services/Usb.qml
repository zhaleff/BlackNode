pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Removable storage state through the shared helper. lsblk and udisks2 are
 * the source of truth; QML only renders the snapshot and requests actions.
 */
Singleton {
    id: root

    readonly property string helperPath: `${Directories.home}/.local/bin/system/device/usb-helper.sh`
    readonly property int pollInterval: 3000

    property var snapshot: ({})
    property bool ok: false
    property string error: ""
    property string busyPath: ""
    property string _action: ""

    readonly property var devices: root.snapshot.devices ?? []
    readonly property int mountedCount: {
        let count = 0;
        for (const disk of root.devices)
            for (const part of disk.partitions ?? [])
                if (part.mounted) count++;
        return count;
    }

    signal actionFinished(string action, int exitCode, string message)

    function refresh() {
        if (!snapshotProc.running) snapshotProc.running = true;
    }

    function runCommand(args, action) {
        if (actionProc.running) return false;
        root._action = action ?? "";
        actionProc.command = ["bash", root.helperPath].concat(args);
        actionProc.running = true;
        return true;
    }

    function mount(path, readOnly) {
        return root.runCommand(["mount", path, readOnly ? "ro" : "rw"], `mount:${path}`);
    }
    function unmount(path) { return root.runCommand(["unmount", path], `unmount:${path}`); }
    function eject(disk) { return root.runCommand(["eject", disk], `eject:${disk}`); }

    function openFolder(path) {
        Quickshell.execDetached(["dolphin", path]);
    }

    function formatSize(bytes) {
        const value = Number(bytes) || 0;
        const units = ["B", "KB", "MB", "GB", "TB"];
        let size = value;
        let index = 0;
        while (size >= 1000 && index < units.length - 1) {
            size /= 1000;
            index++;
        }
        const text = size >= 100 ? Math.round(size)
            : size >= 10 ? size.toFixed(1)
                : size.toFixed(2);
        return `${text} ${units[index]}`;
    }

    Process {
        id: snapshotProc
        command: ["bash", root.helperPath, "snapshot"]

        stdout: StdioCollector {
            id: snapshotOutput
        }

        onExited: (exitCode, exitStatus) => {
            let data = {};
            try {
                data = JSON.parse(snapshotOutput.text || "{}");
            } catch (error) {
                data = {};
            }
            root.snapshot = data;
            root.ok = data.ok === true;
            root.error = data.error ?? (root.ok ? "" : "Storage helper failed");
        }
    }

    Process {
        id: actionProc

        stdout: StdioCollector {
            id: actionOutput
        }

        onExited: (exitCode, exitStatus) => {
            let data = {};
            try {
                data = JSON.parse(actionOutput.text || "{}");
            } catch (error) {
                data = {};
            }
            const action = root._action;
            root._action = "";
            root.busyPath = "";
            root.actionFinished(action, exitCode, data.error ?? data.message ?? "");
            root.refresh();
        }
    }
}

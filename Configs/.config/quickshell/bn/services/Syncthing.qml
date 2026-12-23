pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Syncthing REST state. The helper script owns the API (key, address and
 * endpoints); QML only reads snapshots and asks the helper to act.
 * Syncthing stays the source of truth, nothing is cached locally.
 */
Singleton {
    id: root

    readonly property string helperPath: `${Directories.home}/.local/bin/system/syncthing.sh`
    readonly property int pollInterval: 7000

    property var snapshot: ({})
    property bool ok: false
    property string error: ""
    property string webUrl: "http://127.0.0.1:8384"
    property string _action: ""

    signal actionFinished(string action, int exitCode)

    readonly property var folders: root.snapshot.folders ?? []
    readonly property var devices: root.snapshot.devices ?? []
    readonly property bool paused: root.snapshot.paused ?? false
    readonly property string version: root.snapshot.version ?? ""
    readonly property int uptime: root.snapshot.uptime ?? 0
    readonly property string myID: root.snapshot.myID ?? ""
    readonly property string state: {
        if (!root.ok) return "disconnected";
        if (root.paused) return "paused";
        if (root.folders.some(folder => folder.state === "error")) return "error";
        if (root.folders.some(folder => folder.state === "syncing")) return "syncing";
        return "idle";
    }

    function refresh() {
        if (snapshotProc.running) return;
        snapshotProc.running = true;
    }

    function runCommand(args, action) {
        if (actionProc.running) return false;
        root._action = action ?? "";
        actionProc.command = ["bash", root.helperPath].concat(args);
        actionProc.running = true;
        return true;
    }

    function pauseAll() { root.runCommand(["pause-all"]); }
    function resumeAll() { root.runCommand(["resume-all"]); }
    function pauseFolder(id) { root.runCommand(["pause-folder", id]); }
    function resumeFolder(id) { root.runCommand(["resume-folder", id]); }
    function pauseDevice(id) { root.runCommand(["pause-device", id]); }
    function resumeDevice(id) { root.runCommand(["resume-device", id]); }
    function rescanFolder(id) { return root.runCommand(["rescan-folder", id], `rescan:${id}`); }
    function rescanAll() { return root.runCommand(["rescan-all"], "rescan:*"); }

    function openFolder(path) {
        let resolved = String(path ?? "");
        if (resolved.startsWith("~/")) resolved = `${Directories.home}${resolved.slice(1)}`;
        else if (!resolved.startsWith("/")) resolved = `${Directories.home}/${resolved}`;
        Quickshell.execDetached(["dolphin", resolved]);
    }

    function openWebUi() {
        Quickshell.execDetached(["xdg-open", root.webUrl]);
    }

    Timer {
        interval: root.pollInterval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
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
            root.error = data.error ?? (root.ok ? "" : "Syncthing is not reachable");
            if (data.url) root.webUrl = data.url;
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {}

        onExited: (exitCode, exitStatus) => {
            const action = root._action;
            root._action = "";
            if (action.length > 0) root.actionFinished(action, exitCode);
            root.refresh();
        }
    }
}

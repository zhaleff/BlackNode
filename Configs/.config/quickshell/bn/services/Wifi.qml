pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * NetworkManager WiFi state through the shared helper. The helper owns nmcli
 * parsing and actions; QML only renders the snapshot and asks it to act.
 */
Singleton {
    id: root

    readonly property string helperPath: `${Directories.home}/.local/bin/system/network/wifi-helper.sh`
    readonly property int pollInterval: 7000

    property var snapshot: ({})
    property bool ok: false
    property string error: ""
    property var details: ({})
    property string _action: ""
    property var _pendingPassword: null

    readonly property bool enabled: root.snapshot.enabled ?? false
    readonly property string activeSsid: root.snapshot.activeSsid ?? ""
    readonly property string ip: root.snapshot.ip ?? ""
    readonly property string gateway: root.snapshot.gateway ?? ""
    readonly property string dns: root.snapshot.dns ?? ""
    readonly property string mac: root.snapshot.mac ?? ""
    readonly property string device: root.snapshot.device ?? ""
    readonly property var networks: root.snapshot.networks ?? []
    readonly property var saved: root.snapshot.saved ?? []
    readonly property var activeNetwork: {
        return root.networks.find(network => network.active)
            ?? (root.activeSsid.length > 0
                ? { ssid: root.activeSsid, signal: -1, security: "", secure: false, saved: true, active: true }
                : null);
    }

    signal actionFinished(string action, int exitCode, string message)

    function refresh() {
        if (!snapshotProc.running) snapshotProc.running = true;
    }

    function runCommand(args, action, password) {
        if (actionProc.running) return false;
        root._action = action ?? "";
        root._pendingPassword = password === undefined ? null : password;
        actionProc.command = ["bash", root.helperPath].concat(args);
        actionProc.running = true;
        return true;
    }

    function scan() { return root.runCommand(["scan"], "scan"); }
    function toggle() { return root.runCommand(["toggle"], "toggle"); }
    function connectNetwork(ssid, password) {
        return root.runCommand(["connect", ssid], `connect:${ssid}`, password ?? "");
    }
    function disconnect() { return root.runCommand(["disconnect"], "disconnect"); }
    function forget(name) { return root.runCommand(["forget", name], `forget:${name}`); }
    function setOption(name, key, value) {
        return root.runCommand(["set-option", name, key, value], `option:${key}`);
    }

    function loadDetails(name) {
        if (detailsProc.running) return;
        detailsProc.command = ["bash", root.helperPath, "details", name];
        detailsProc.running = true;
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
            root.error = data.error ?? (root.ok ? "" : "WiFi helper failed");
        }
    }

    Process {
        id: detailsProc

        stdout: StdioCollector {
            id: detailsOutput
        }

        onExited: (exitCode, exitStatus) => {
            let data = {};
            try {
                data = JSON.parse(detailsOutput.text || "{}");
            } catch (error) {
                data = {};
            }
            root.details = data;
        }
    }

    Process {
        id: actionProc
        stdinEnabled: true

        stdout: StdioCollector {
            id: actionOutput
        }

        onRunningChanged: {
            if (!running || root._pendingPassword === null) return;
            write(`${root._pendingPassword}\n`);
            root._pendingPassword = null;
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
            root.actionFinished(action, exitCode, data.error ?? "");
            root.refresh();
        }
    }
}

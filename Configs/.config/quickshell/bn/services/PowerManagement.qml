pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool ready: false
    property bool busy: false
    property string lastError: ""

    property bool autoCpufreqActive: false
    property bool autoCpufreqEnabled: false
    property bool thermaldActive: false
    property bool thermaldEnabled: false
    property bool ppdActive: false
    property bool hasAutoCpufreq: false
    property bool hasThermald: false
    property bool hasPowerProfiles: false

    // "performance" | "powersave" | "reset" (unknown default)
    property string forcedProfile: "reset"

    readonly property string profileLabel: {
        if (root.forcedProfile === "performance") return "Performance";
        if (root.forcedProfile === "powersave") return "Power saver";
        return "Balanced";
    }

    function refresh() {
        if (statusProc.running) return;
        statusProc.buffer = "";
        statusProc.running = true;
    }

    function runAction(cmd) {
        if (root.busy) return;
        root.busy = true;
        root.lastError = "";
        actionProc.command = ["bash", "-c", cmd];
        actionProc.running = true;
    }

    function setProfile(profile) {
        root.forcedProfile = profile;
        root.runAction(`pkexec auto-cpufreq --force ${profile}`);
    }

    function toggleAutoCpufreq() {
        const cmd = root.autoCpufreqActive
            ? "pkexec systemctl stop auto-cpufreq"
            : "pkexec systemctl start auto-cpufreq";
        root.runAction(cmd);
    }

    function toggleThermald() {
        const cmd = root.thermaldActive
            ? "pkexec systemctl stop thermald"
            : "pkexec systemctl start thermald";
        root.runAction(cmd);
    }

    function setAutoCpufreqEnabled(enable) {
        const cmd = enable
            ? "pkexec systemctl enable --now auto-cpufreq"
            : "pkexec systemctl disable --now auto-cpufreq";
        root.runAction(cmd);
    }

    function setThermaldEnabled(enable) {
        const cmd = enable
            ? "pkexec systemctl enable --now thermald"
            : "pkexec systemctl disable --now thermald";
        root.runAction(cmd);
    }

    Process {
        id: statusProc
        property string buffer: ""
        command: ["bash", "-c",
            "echo has_auto=$(command -v auto-cpufreq >/dev/null && echo 1 || echo 0);"
            + "echo has_thermald=$(command -v thermald >/dev/null && echo 1 || echo 0);"
            + "echo has_ppd=$(command -v powerprofilesctl >/dev/null && echo 1 || echo 0);"
            + "echo auto_active=$(systemctl is-active auto-cpufreq 2>/dev/null || true);"
            + "echo auto_enabled=$(systemctl is-enabled auto-cpufreq 2>/dev/null || true);"
            + "echo thermald_active=$(systemctl is-active thermald 2>/dev/null || true);"
            + "echo thermald_enabled=$(systemctl is-enabled thermald 2>/dev/null || true);"
            + "echo ppd_active=$(systemctl is-active power-profiles-daemon 2>/dev/null || true);"
            + "echo forced=$(cat /var/lib/auto-cpufreq/force_state 2>/dev/null || echo reset)"
        ]
        stdout: SplitParser {
            onRead: data => { statusProc.buffer += data + "\n"; }
        }
        onExited: (exitCode, exitStatus) => {
            const lines = statusProc.buffer.split("\n");
            for (const line of lines) {
                const idx = line.indexOf("=");
                if (idx < 0) continue;
                const key = line.slice(0, idx).trim();
                const value = line.slice(idx + 1).trim();
                if (key === "has_auto") root.hasAutoCpufreq = value === "1";
                else if (key === "has_thermald") root.hasThermald = value === "1";
                else if (key === "has_ppd") root.hasPowerProfiles = value === "1";
                else if (key === "auto_active") root.autoCpufreqActive = value === "active";
                else if (key === "auto_enabled") root.autoCpufreqEnabled = value === "enabled";
                else if (key === "thermald_active") root.thermaldActive = value === "active";
                else if (key === "thermald_enabled") root.thermaldEnabled = value === "enabled";
                else if (key === "ppd_active") root.ppdActive = value === "active";
                else if (key === "forced") {
                    const v = value.toLowerCase();
                    if (v === "performance" || v === "powersave" || v === "reset") root.forcedProfile = v;
                    else root.forcedProfile = "reset";
                }
            }
            root.ready = true;
            statusProc.buffer = "";
        }
    }

    Process {
        id: actionProc
        onExited: (exitCode, exitStatus) => {
            root.busy = false;
            if (exitCode !== 0) root.lastError = "Action failed or was cancelled";
            refreshTimer.restart();
        }
    }

    Timer {
        id: refreshTimer
        interval: 800
        onTriggered: root.refresh()
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}

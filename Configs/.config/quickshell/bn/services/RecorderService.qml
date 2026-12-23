pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Screen recording backend. Owns gpu-screen-recorder, slurp, the timer and the saved
 * file notification; the toolbar only reads state and calls methods.
 */
Singleton {
    id: root

    readonly property string saveDir: `${Directories.home}/Videos/Recordings`
    readonly property bool isRecording: root.state === "recording"
    readonly property string elapsedLabel: `${root.pad(Math.floor(root.elapsedSeconds / 60))}:${root.pad(root.elapsedSeconds % 60)}`

    property string state: "idle"
    property string mode: "screen"
    property bool recordAudio: true
    property bool recordMic: false
    property int fps: 60
    property bool showCursor: true
    property bool selecting: false
    property int elapsedSeconds: 0
    property string lastRecording: ""
    property string error: ""

    function pad(value) {
        return String(value).padStart(2, "0");
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }


    function startRecording() {
        if (root.isRecording || root.selecting) return;
        root.error = "";
        if (root.mode === "area") {
            root.selecting = true;
            slurpProc.running = true;
            return;
        }
        root._prepare("");
    }

    function _prepare(geometry) {
        prepareProc.geometry = geometry;
        prepareProc.command = ["mkdir", "-p", root.saveDir];
        prepareProc.running = true;
    }

    function _start(geometry) {
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm.ss");
        root.lastRecording = `${root.saveDir}/recording-${stamp}.mp4`;

        const args = ["gpu-screen-recorder", "-f", String(root.fps), "-ac", "aac", "-o", root.lastRecording];
        args.push("-cursor", root.showCursor ? "yes" : "no");
        if (geometry.length > 0) {
            const match = geometry.match(/^(\d+),(\d+) (\d+)x(\d+)$/);
            if (!match) {
                root.error = "Invalid area selection";
                return;
            }
            args.push("-w", "region", "-region", `${match[3]}x${match[4]}+${match[1]}+${match[2]}`);
        } else {
            args.push("-w", "screen");
        }

        const audio = [];
        if (root.recordAudio) audio.push("default_output");
        if (root.recordMic) audio.push("default_input");
        if (audio.length > 0) args.push("-a", audio.join("|"));

        recorder.command = args;
        recorder.running = true;
        root.state = "recording";
        root.elapsedSeconds = 0;
        elapsedTimer.restart();
    }

    function stopRecording() {
        if (!root.isRecording || !recorder.running) return;
        const pid = recorder.processId;
        if (pid === null || pid === undefined) {
            recorder.running = false;
            return;
        }
        killProc.command = ["kill", "-INT", String(pid)];
        killProc.running = true;
    }

    function _finish() {
        root.state = "idle";
        elapsedTimer.stop();
        if (root.lastRecording.length === 0) return;
        verifyProc.path = root.lastRecording;
        verifyProc.command = ["test", "-s", root.lastRecording];
        verifyProc.running = true;
    }

    function _notify(path) {
        const quoted = root.shellQuote(path);
        const command = `if command -v dunstify >/dev/null 2>&1; then`
            + ` action=$(dunstify -a 'Screen Recorder' -u normal`
            + ` -A 'open,Open video' -A 'default,Open video'`
            + ` 'Recording saved' ${quoted});`
            + ` case "$action" in open|default|2) nohup xdg-open ${quoted} >/dev/null 2>&1 & ;; esac;`
            + ` else notify-send -a 'Screen Recorder' 'Recording saved' ${quoted}; fi`;
        notifyProc.command = ["bash", "-c", command];
        notifyProc.running = true;
    }

    Process {
        id: slurpProc
        command: ["slurp"]
        stdout: StdioCollector {
            id: slurpOutput
        }
        onExited: (exitCode, exitStatus) => {
            root.selecting = false;
            if (exitCode !== 0) return;
            const geometry = slurpOutput.text.trim();
            if (geometry.length > 0) root._prepare(geometry);
        }
    }

    Process {
        id: prepareProc
        property string geometry: ""
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) root._start(prepareProc.geometry);
            else root.error = "Could not create the recordings folder";
        }
    }

    Process {
        id: recorder
        onExited: (exitCode, exitStatus) => root._finish()
    }

    Process {
        id: killProc
    }

    Process {
        id: verifyProc
        property string path: ""
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root._notify(verifyProc.path);
            } else {
                root.error = "Recording failed";
                Quickshell.execDetached(["notify-send", "-a", "Screen Recorder", "-u", "critical",
                    "Recording failed", "No output file was written"]);
            }
        }
    }

    Process {
        id: notifyProc
    }

    Timer {
        id: elapsedTimer
        interval: 1000
        repeat: true
        onTriggered: root.elapsedSeconds++
    }
}

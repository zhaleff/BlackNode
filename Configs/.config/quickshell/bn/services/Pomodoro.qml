pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Pomodoro state machine. Timestamps keep the count accurate across suspend
 * and timer drift. The singleton is kept alive by its scope so a running
 * session continues with the panel closed.
 */
Singleton {
    id: root

    readonly property int focusDuration: 25 * 60
    readonly property int shortDuration: 5 * 60
    readonly property int longDuration: 15 * 60
    readonly property int cyclesBeforeLong: 4

    readonly property int durationSeconds: root.durationFor(root.phase)
    readonly property real progress: root.durationSeconds > 0
        ? 1 - root.remainingSeconds / root.durationSeconds
        : 0
    readonly property string timeLabel: `${root.pad(Math.floor(root.remainingSeconds / 60))}:${root.pad(root.remainingSeconds % 60)}`
    readonly property string phaseLabel: root.phase === "focus"
        ? "Focus"
        : root.phase === "short" ? "Short break" : "Long break"

    readonly property bool endingSoon: root.running
        && root.remainingSeconds > 0 && root.remainingSeconds <= 5
    readonly property int cycleProgress: root.phase === "long"
        ? root.cyclesBeforeLong
        : root.completedFocus % root.cyclesBeforeLong
    readonly property string storageDir: `${Quickshell.env("XDG_CACHE_HOME") || `${Directories.home}/.cache`}/quickshell`
    readonly property string storagePath: `${root.storageDir}/pomodoro_state.json`

    property string phase: "focus"
    property bool running: false
    property int remainingSeconds: root.focusDuration
    property int completedFocus: 0
    property double endTimestamp: 0
    property bool _restored: false
    property bool _fileReady: false

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function saveState() {
        if (!root._restored || saveProc.running) return;
        const payload = JSON.stringify({
            mode: root.phase,
            remainingSeconds: root.remainingSeconds,
            completedSessions: root.completedFocus,
            isRunning: root.running,
            lastSavedTimestamp: Date.now()
        });
        saveProc.command = ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && tmp=$(mktemp ${root.shellQuote(root.storageDir + "/.pomodoro.XXXXXX")})`
            + ` && printf '%s' ${root.shellQuote(payload)} > "$tmp"`
            + ` && mv "$tmp" ${root.shellQuote(root.storagePath)}`];
        saveProc.running = true;
    }

    function restoreState(raw) {
        let data = null;
        try {
            data = JSON.parse(raw || "{}");
        } catch (error) {
            data = null;
        }
        root._restored = true;
        if (!data || typeof data !== "object" || data.remainingSeconds === undefined) return;

        const savedMode = data.mode === "short" || data.mode === "long" ? data.mode : "focus";
        const savedCompleted = Math.max(0, Math.floor(Number(data.completedSessions) || 0));
        const savedRemaining = Math.max(0, Math.floor(Number(data.remainingSeconds) || 0));
        const savedRunning = data.isRunning === true;
        const savedAt = Number(data.lastSavedTimestamp) || 0;

        let remaining = savedRemaining;
        if (savedRunning && savedAt > 0) {
            const elapsed = Math.max(0, Math.floor((Date.now() - savedAt) / 1000));
            remaining = Math.max(0, savedRemaining - elapsed);
        }

        root.phase = savedMode;
        root.completedFocus = savedCompleted;
        root.remainingSeconds = remaining;
        root.running = false;
        root.endTimestamp = 0;

        if (savedRunning) {
            if (remaining > 0) {
                root.running = true;
                root.endTimestamp = Date.now() + remaining * 1000;
            } else {
                root.advance(true);
            }
        }
        root.syncIdleInhibit();
    }

    function pad(value) {
        return String(value).padStart(2, "0");
    }

    function durationFor(phase) {
        if (phase === "short") return root.shortDuration;
        if (phase === "long") return root.longDuration;
        return root.focusDuration;
    }

    function setPhase(phase) {
        root.running = false;
        root.endTimestamp = 0;
        root.phase = phase;
        root.remainingSeconds = root.durationFor(phase);
        root.syncIdleInhibit();
        root.saveState();
    }

    function start() {
        if (root.running || root.remainingSeconds <= 0) return;
        root.running = true;
        root.endTimestamp = Date.now() + root.remainingSeconds * 1000;
        root.syncIdleInhibit();
        root.saveState();
    }

    function pause() {
        if (!root.running) return;
        root.remainingSeconds = Math.max(0, Math.ceil((root.endTimestamp - Date.now()) / 1000));
        root.running = false;
        root.endTimestamp = 0;
        root.syncIdleInhibit();
        root.saveState();
    }

    function toggle() {
        if (root.running) root.pause();
        else root.start();
    }

    function reset() {
        root.running = false;
        root.endTimestamp = 0;
        root.remainingSeconds = root.durationFor(root.phase);
        root.syncIdleInhibit();
        root.saveState();
    }

    function skip() {
        root.advance(false);
    }

    function advance(completed) {
        const wasFocus = root.phase === "focus";
        if (wasFocus && completed) root.completedFocus++;

        if (wasFocus) {
            root.phase = completed && root.completedFocus % root.cyclesBeforeLong === 0
                ? "long"
                : "short";
        } else {
            root.phase = "focus";
        }

        root.running = false;
        root.endTimestamp = 0;
        root.remainingSeconds = root.durationFor(root.phase);
        root.syncIdleInhibit();
        root.saveState();

        if (!completed) return;
        root.playSound("alarm-clock-elapsed");
        if (wasFocus) {
            root.notify("Focus complete",
                root.phase === "long" ? "Take a long break" : "Take a short break");
        } else {
            root.notify("Break over", "Back to focus");
        }
    }

    function syncIdleInhibit() {
        const action = root.running && root.phase === "focus" ? "stayAwake" : "dismiss";
        Quickshell.execDetached(["bash", "-c",
            `qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call idleguard ${action}`]);
    }

    function notify(title, body) {
        Quickshell.execDetached([
            "notify-send", "-a", "Pomodoro", "-u", "critical",
            "-i", "appointment-soon", title, body
        ]);
    }

    // Short cue from the freedesktop sound theme; degrades to silence.
    function playSound(name) {
        const file = `/usr/share/sounds/freedesktop/stereo/${name}.oga`;
        Quickshell.execDetached(["bash", "-c",
            `if command -v canberra-gtk-play >/dev/null 2>&1; then canberra-gtk-play -i ${name};`
            + ` elif command -v paplay >/dev/null 2>&1; then paplay ${file};`
            + ` elif command -v pw-play >/dev/null 2>&1; then pw-play ${file}; fi`]);
    }

    function tick() {
        if (!root.running) return;
        const left = Math.max(0, Math.ceil((root.endTimestamp - Date.now()) / 1000));
        if (left === root.remainingSeconds) return;
        root.remainingSeconds = left;
        if (left > 0 && left <= 5) root.playSound("bell");
        if (left <= 0) root.advance(true);
    }

    // Called by the always-loaded scope so the singleton exists from startup.
    function keepAlive() {}

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: root.tick()
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.running && root._restored
        onTriggered: root.saveState()
    }

    Component.onCompleted: prepareProc.running = true

    Process {
        id: prepareProc
        command: ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && [ -f ${root.shellQuote(root.storagePath)} ]`
            + ` || printf '%s' '{"mode":"focus","remainingSeconds":1500,"completedSessions":0,"isRunning":false,"lastSavedTimestamp":0}'`
            + ` > ${root.shellQuote(root.storagePath)}`]
        onExited: root._fileReady = true
    }

    FileView {
        id: stateFile
        path: root._fileReady ? root.storagePath : ""
        onLoaded: root.restoreState(stateFile.text())
        onLoadFailed: error => root.restoreState("")
    }

    Process {
        id: saveProc
    }
}

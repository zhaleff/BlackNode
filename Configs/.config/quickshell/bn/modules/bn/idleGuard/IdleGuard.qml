import qs.modules.bn.idleGuard
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Idle warning driven by hypridle (which owns the idle timers): a listener
 * calls `idleguard warn` before dimming/locking and `idleguard resume` when
 * activity returns. Timeouts are read from hypridle.conf so the countdown
 * reflects the real time left until the lock.
 *
 * Moving the mouse triggers `on-resume`, so dismissing immediately would make
 * the pill impossible to use. Instead, activity pauses the countdown and
 * holds the pill briefly (grace) so "Stay awake" stays reachable, then exits
 * with a spring animation. "Stay awake" holds a real Wayland idle inhibitor.
 *
 * Animation hierarchy (purpose -> timing, interruptible):
 *  1. Container enter/exit: spring scale + fade, ~320ms / 180ms — presence.
 *  2. State transitions: one state component mounted at a time, pill color
 *     280ms snappy + width micro-bounce + content fade-in 160ms — warning ->
 *     grace -> inhibited continuity, never overlapping widths.
 *  3. Micro feedback: shared button hover/press states; countdown text
 *     updates once per second with no scale or opacity pulse.
 */
Scope {
    id: root

    readonly property int inhibitSeconds: 10 * 60
    readonly property int graceSeconds: 5

    // Defaults match Configs/.config/hypr/hypridle.conf, synced on load.
    property int warnTimeout: 270
    property int dimTimeout: 300
    property int lockTimeout: 420
    readonly property int warningSeconds: Math.max(1, root.lockTimeout - root.warnTimeout)
    readonly property int dimAfterWarn: Math.max(0, root.dimTimeout - root.warnTimeout)

    property string mode: "hidden" // hidden | warning | inhibited
    property bool closing: false
    property bool grace: false
    property int warningLeft: root.warningSeconds
    property int inhibitLeft: root.inhibitSeconds
    readonly property bool open: root.mode !== "hidden" || root.closing

    readonly property string hypridlePath: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/hypr/hypridle.conf";
    }

    FileView {
        path: root.hypridlePath
        watchChanges: true
        onLoadedChanged: {
            if (loaded) root.syncFromHypridle(text());
        }
        onLoadFailed: error => {}
    }

    function syncFromHypridle(text) {
        let warn = -1;
        let dim = -1;
        let lock = -1;
        for (const block of String(text).split(/listener\s*\{/).slice(1)) {
            const body = block.split("}")[0] ?? "";
            const m = body.match(/timeout\s*=\s*(\d+)/);
            if (!m) continue;
            const t = Number(m[1]);
            if (/on-timeout\s*=.*idleguard\s+warn/.test(body)) warn = t;
            else if (/on-timeout\s*=.*loginctl\s+lock-session/.test(body)) lock = t;
            else if (/on-timeout\s*=.*brightnessctl\s+-s\s+set/.test(body)) dim = t;
        }
        if (warn >= 0) root.warnTimeout = warn;
        if (dim > warn) root.dimTimeout = dim;
        if (lock > warn) root.lockTimeout = lock;
        if (root.mode === "warning" && !root.grace) root.warningLeft = root.warningSeconds;
    }

    function startWarning() {
        if (root.mode !== "hidden" && !root.closing) return;
        closeTimer.stop();
        root.closing = false;
        root.grace = false;
        root.mode = "warning";
        root.warningLeft = root.warningSeconds;
        warningTimer.restart();
    }

    function dismissWarning() {
        if (root.mode !== "warning") return;
        root.grace = false;
        warningTimer.stop();
        graceTimer.stop();
        root.beginClose();
    }

    function resume() {
        if (root.mode !== "warning" || root.grace) return;
        // hypridle reset its timers on activity: pause the countdown and
        // keep the actions reachable for a short, bounded grace window.
        root.grace = true;
        warningTimer.stop();
        graceTimer.restart();
    }

    function stayAwake() {
        if (root.mode === "inhibited") {
            root.inhibitLeft = root.inhibitSeconds;
            inhibitTimer.restart();
            return;
        }
        closeTimer.stop();
        root.closing = false;
        root.grace = false;
        root.mode = "inhibited";
        root.inhibitLeft = root.inhibitSeconds;
        warningTimer.stop();
        graceTimer.stop();
        inhibitTimer.restart();
    }

    function cancelInhibit() {
        if (root.mode !== "inhibited") return;
        inhibitTimer.stop();
        root.beginClose();
    }

    function beginClose() {
        if (root.closing) return;
        root.closing = true;
        closeTimer.restart();
    }

    function finishClose() {
        root.mode = "hidden";
        root.closing = false;
        root.grace = false;
    }

    function lockNow() {
        root.mode = "hidden";
        root.closing = false;
        root.grace = false;
        warningTimer.stop();
        graceTimer.stop();
        inhibitTimer.stop();
        closeTimer.stop();
        Quickshell.execDetached(["loginctl", "lock-session"]);
    }

    Timer {
        id: closeTimer
        interval: 240
        onTriggered: root.finishClose()
    }

    Timer {
        id: graceTimer
        interval: root.graceSeconds * 1000
        onTriggered: root.dismissWarning()
    }

    Timer {
        id: warningTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.warningLeft = Math.max(0, root.warningLeft - 1);
            if (root.warningLeft <= 0) root.dismissWarning();
        }
    }

    Timer {
        id: inhibitTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.inhibitLeft = Math.max(0, root.inhibitLeft - 1);
            if (root.inhibitLeft <= 0) root.cancelInhibit();
        }
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: IdleGuardPanel {
            mode: root.mode
            closing: root.closing
            grace: root.grace
            warningLeft: root.warningLeft
            warningSeconds: root.warningSeconds
            dimAfterWarn: root.dimAfterWarn
            inhibitLeft: root.inhibitLeft
            inhibitSeconds: root.inhibitSeconds
            onStayAwakeRequested: root.stayAwake()
            onLockRequested: root.lockNow()
            onDismissRequested: {
                if (root.mode === "inhibited") root.cancelInhibit();
                else root.dismissWarning();
            }
        }
    }

    IpcHandler {
        target: "idleguard"

        function dismiss(): void {
            if (root.mode === "inhibited") root.cancelInhibit();
            else root.dismissWarning();
        }

        function stayAwake(): void {
            root.stayAwake();
        }

        function warn(): void {
            root.startWarning();
        }

        function resume(): void {
            root.resume();
        }

        function lock(): void {
            root.lockNow();
        }
    }
}

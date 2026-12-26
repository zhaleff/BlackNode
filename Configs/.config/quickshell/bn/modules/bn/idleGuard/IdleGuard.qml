import qs.modules.bn.idleGuard
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Idle warning driven by hypridle (which owns the idle timers): a listener
 * calls `idleguard warn` before dimming/locking and `idleguard resume` when
 * activity returns. Timeouts are read from hypridle.conf so the countdown
 * reflects the real time left until the lock, not a fixed 30 seconds.
 * "Stay awake" holds a real Wayland idle inhibitor for 10 minutes while the
 * compact pill is open.
 */
Scope {
    id: root

    readonly property int inhibitSeconds: 10 * 60

    // Defaults match Configs/.config/hypr/hypridle.conf, synced on load.
    property int warnTimeout: 270
    property int dimTimeout: 300
    property int lockTimeout: 420
    readonly property int warningSeconds: Math.max(1, root.lockTimeout - root.warnTimeout)
    readonly property int dimAfterWarn: Math.max(0, root.dimTimeout - root.warnTimeout)

    property string mode: "hidden" // hidden | warning | inhibited
    property int warningLeft: root.warningSeconds
    property int inhibitLeft: root.inhibitSeconds
    readonly property bool open: root.mode !== "hidden"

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
        if (root.mode === "warning") root.warningLeft = root.warningSeconds;
    }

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

    function startWarning() {
        if (root.mode !== "hidden") return;
        root.mode = "warning";
        root.warningLeft = root.warningSeconds;
        warningTimer.restart();
    }

    function dismissWarning() {
        if (root.mode !== "warning") return;
        root.mode = "hidden";
        warningTimer.stop();
    }

    function resume() {
        if (root.mode === "warning") root.dismissWarning();
    }

    function stayAwake() {
        if (root.mode === "inhibited") {
            root.inhibitLeft = root.inhibitSeconds;
            inhibitTimer.restart();
            return;
        }
        root.mode = "inhibited";
        root.inhibitLeft = root.inhibitSeconds;
        warningTimer.stop();
        inhibitTimer.restart();
    }

    function cancelInhibit() {
        if (root.mode !== "inhibited") return;
        root.mode = "hidden";
        inhibitTimer.stop();
    }

    function lockNow() {
        root.mode = "hidden";
        warningTimer.stop();
        inhibitTimer.stop();
        Quickshell.execDetached(["loginctl", "lock-session"]);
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

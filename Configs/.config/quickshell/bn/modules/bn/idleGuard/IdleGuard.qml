import qs.modules.bn.idleGuard
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Idle warning driven by hypridle (which owns the idle timers): a listener
 * calls `idleguard warn` shortly before dimming/locking. "Stay awake" holds a
 * real Wayland idle inhibitor for 10 minutes while the compact pill is open.
 */
Scope {
    id: root

    readonly property int warningSeconds: 30
    readonly property int inhibitSeconds: 10 * 60

    property string mode: "hidden" // hidden | warning | inhibited
    property int warningLeft: root.warningSeconds
    property int inhibitLeft: root.inhibitSeconds
    readonly property bool open: root.mode !== "hidden"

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
            inhibitLeft: root.inhibitLeft
            warningTotal: root.warningSeconds
            inhibitTotal: root.inhibitSeconds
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

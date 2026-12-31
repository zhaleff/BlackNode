import qs.modules.bn.idleGuard
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

/**
 * Single owner of idle policy: the warning pill (driven by hypridle IPC),
 * the Wayland idle inhibitor ("stay awake"), and the Idle toolbar opened
 * from Waybar. hypridle remains the source of truth for idle timers: its
 * listener calls `idleguard warn` before dimming/locking and `idleguard
 * resume` on activity. Enabling the Wayland inhibitor pauses hypridle's
 * timers in the compositor, so no custom timers or config edits are needed.
 *
 * Inhibition lives on a tiny always-mapped, click-through helper window so
 * it survives closing the menu or warning pill, with no pill left on screen.
 * Waybar reflects it via `idleguard status` and refreshes on SIGRTMIN+9.
 *
 * Public IPC surface (target `idleguard`):
 *  warn / resume          hypridle hooks (also usable manually)
 *  stayAwake              enable indefinite inhibition (Pomodoro uses this)
 *  setInhibit(seconds)    0 = off, -1 = indefinite, >0 = seconds
 *  toggleInhibit          toggle indefinite stay-awake (Waybar right click)
 *  cancelStayAwake        disable inhibition only
 *  dismiss                dismiss warning and disable inhibition (Pomodoro off)
 *  lock                   lock session now
 *  toggleMenu / showMenu / hideMenu
 *  status()               JSON { inhibiting, remaining, duration, warning }
 */
Scope {
    id: root

    readonly property int graceSeconds: 5

    // Defaults match Configs/.config/hypr/hypridle.conf, synced on load.
    property int warnTimeout: 270
    property int dimTimeout: 300
    property int lockTimeout: 420
    readonly property int warningSeconds: Math.max(1, root.lockTimeout - root.warnTimeout)
    readonly property int dimAfterWarn: Math.max(0, root.dimTimeout - root.warnTimeout)

    // Warning pill: hidden | warning (+ grace while activity pauses countdown).
    property string mode: "hidden"
    property bool closing: false
    property bool grace: false
    property int warningLeft: root.warningSeconds
    readonly property bool open: root.mode !== "hidden" || root.closing

    // Idle toolbar popup (top center, below Waybar).
    property bool menuOpen: false
    property bool pendingMenuOpen: false

    // Inhibition: duration 0 = off, -1 = indefinite, >0 = chosen seconds.
    property int inhibitDuration: 0
    property int inhibitLeft: 0
    readonly property bool inhibiting: root.inhibitDuration !== 0
    readonly property int inhibitMinuteBucket: root.inhibitLeft < 0
        ? -1
        : Math.ceil(root.inhibitLeft / 60)

    onInhibitingChanged: root.notifyWaybar()
    onInhibitDurationChanged: root.notifyWaybar()
    onInhibitMinuteBucketChanged: {
        if (root.inhibiting) root.notifyWaybar();
    }

    readonly property string hypridlePath: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/hypr/hypridle.conf";
    }

    function notifyWaybar() {
        Quickshell.execDetached(["pkill", "-RTMIN+9", "waybar"]);
    }

    function formatCountdown(seconds) {
        if (seconds < 0) return "∞";
        const value = Math.max(0, seconds);
        if (value < 60) return `${value}s`;
        return `${Math.floor(value / 60)}:${String(value % 60).padStart(2, "0")}`;
    }

    function setInhibit(seconds) {
        const value = seconds < 0 ? -1 : Math.max(0, Math.floor(seconds));
        inhibitTimer.stop();
        root.inhibitDuration = value;
        root.inhibitLeft = value;
        if (value > 0) inhibitTimer.restart();
        // Enabling stay-awake resolves any active warning immediately:
        // there is nothing left to warn about while inhibited.
        if (value !== 0) root.finishClose();
    }

    function cancelInhibit() {
        setInhibit(0);
    }

    function toggleInhibit() {
        setInhibit(root.inhibiting ? 0 : -1);
    }

    function startWarning() {
        if (root.inhibiting) root.setInhibit(0);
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

    function beginClose() {
        if (root.closing) return;
        root.closing = true;
        closeTimer.restart();
    }

    function finishClose() {
        warningTimer.stop();
        graceTimer.stop();
        root.mode = "hidden";
        root.closing = false;
        root.grace = false;
    }

    function lockNow() {
        root.menuOpen = false;
        root.finishClose();
        Quickshell.execDetached(["loginctl", "lock-session"]);
    }

    function showMenu() {
        if (root.menuOpen) {
            if (!menuLoader.item) {
                root.menuOpen = false;
                menuReopenTimer.restart();
                return;
            }
            if (menuLoader.item.closing) root.pendingMenuOpen = true;
            return;
        }
        root.menuOpen = true;
    }

    function hideMenu() {
        if (menuLoader.item) menuLoader.item.requestClose();
        else root.menuOpen = false;
    }

    function toggleMenu() {
        if (root.menuOpen) root.hideMenu();
        else root.showMenu();
    }

    function handleMenuClosed() {
        root.menuOpen = false;
        if (root.pendingMenuOpen) {
            root.pendingMenuOpen = false;
            root.showMenu();
        }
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
            if (root.inhibitDuration <= 0) {
                stop();
                return;
            }
            root.inhibitLeft = Math.max(0, root.inhibitLeft - 1);
            if (root.inhibitLeft <= 0) root.setInhibit(0);
        }
    }

    Timer {
        id: menuReopenTimer
        interval: 30
        onTriggered: root.showMenu()
    }

    // Persistent, invisible, click-through Wayland surface that holds the
    // idle inhibitor independently of any visible panel.
    Loader {
        active: root.inhibiting
        sourceComponent: PanelWindow {
            id: inhibitorWindow

            visible: true
            color: "transparent"
            WlrLayershell.namespace: "quickshell:idle-inhibitor"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: 1
            implicitHeight: 1
            anchors {
                bottom: true
                left: true
            }
            mask: Region {}

            IdleInhibitor {
                window: inhibitorWindow
                enabled: root.inhibiting
            }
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
            onStayAwakeRequested: root.setInhibit(-1)
            onLockRequested: root.lockNow()
            onDismissRequested: root.dismissWarning()
        }
    }

    Loader {
        id: menuLoader
        active: root.menuOpen
        sourceComponent: IdleToolbarPanel {
            inhibitDuration: root.inhibitDuration
            inhibitLeft: root.inhibitLeft
            warningActive: root.mode === "warning"
            lockTimeout: root.lockTimeout
            onInhibitRequested: seconds => {
                root.setInhibit(seconds);
                root.hideMenu();
            }
            onLockRequested: root.lockNow()
            onDismissWarningRequested: {
                root.dismissWarning();
                root.hideMenu();
            }
            onCloseFinished: root.handleMenuClosed()
        }
    }

    IpcHandler {
        target: "idleguard"

        property bool inhibiting: root.inhibiting

        function warn(): void {
            root.startWarning();
        }

        function resume(): void {
            root.resume();
        }

        function stayAwake(): void {
            root.setInhibit(-1);
        }

        function cancelStayAwake(): void {
            root.cancelInhibit();
        }

        function setInhibit(seconds: int): void {
            root.setInhibit(seconds);
        }

        function toggleInhibit(): void {
            root.toggleInhibit();
        }

        function dismiss(): void {
            root.dismissWarning();
            root.cancelInhibit();
        }

        function lock(): void {
            root.lockNow();
        }

        function toggleMenu(): void {
            root.toggleMenu();
        }

        function showMenu(): void {
            root.showMenu();
        }

        function hideMenu(): void {
            root.hideMenu();
        }

        function status(): string {
            return JSON.stringify({
                inhibiting: root.inhibiting,
                remaining: root.inhibitLeft,
                duration: root.inhibitDuration,
                warning: root.mode === "warning"
            });
        }
    }
}

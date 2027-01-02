import qs.modules.bn.weather
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Weather mini widget opened from the Waybar weather module. Reads the same
 * cache as ~/.config/waybar/Scripts/weather/script.py so there is a single
 * fetch loop and no extra network traffic.
 */
Scope {
    id: root

    property real anchorX: -1
    property bool menuOpen: false
    property bool pendingMenuOpen: false
    property var payload: null
    property bool loaded: false

    readonly property string cachePath: {
        const home = Quickshell.env("HOME");
        const state = Quickshell.env("XDG_STATE_HOME");
        const base = state && state.length > 0 ? state : home + "/.local/state";
        return base + "/waybar/weather_cache.json";
    }

    function parsePayload(text) {
        root.loaded = true;
        try {
            const parsed = JSON.parse(String(text ?? ""));
            root.payload = parsed && parsed.data ? parsed : null;
        } catch (error) {
            root.payload = null;
        }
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

    function toggleAt(x: int) {
        root.anchorX = x;
        root.toggleMenu();
    }

    function handleMenuClosed() {
        root.menuOpen = false;
        if (root.pendingMenuOpen) {
            root.pendingMenuOpen = false;
            root.showMenu();
        }
    }

    FileView {
        path: root.cachePath
        watchChanges: true
        onLoaded: root.parsePayload(text())
        onFileChanged: reload()
        onLoadFailed: error => {
            root.loaded = true;
            root.payload = null;
        }
    }

    Timer {
        id: menuReopenTimer
        interval: 30
        onTriggered: root.showMenu()
    }

    Loader {
        id: menuLoader
        active: root.menuOpen
        sourceComponent: WeatherPanel {
            payload: root.payload
            loaded: root.loaded
            anchorX: root.anchorX
            onCloseFinished: root.handleMenuClosed()
        }
    }

    IpcHandler {
        target: "weather"

        function toggle(): void {
            root.toggleMenu();
        }

        function toggleAt(x: int): void {
            root.toggleAt(x);
        }

        function show(): void {
            root.showMenu();
        }

        function hide(): void {
            root.hideMenu();
        }
    }
}

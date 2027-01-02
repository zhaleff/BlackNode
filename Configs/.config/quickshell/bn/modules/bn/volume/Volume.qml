import qs.modules.bn.volume
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Volume mini widget opened from the Waybar WirePlumber module. Uses the
 * shared Audio singleton (PipeWire default sink), so it stays in sync with
 * the OSD and the bar.
 */
Scope {
    id: root

    property real anchorX: -1
    property bool menuOpen: false
    property bool pendingMenuOpen: false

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

    Timer {
        id: menuReopenTimer
        interval: 30
        onTriggered: root.showMenu()
    }

    Loader {
        id: menuLoader
        active: root.menuOpen
        sourceComponent: VolumePanel {
            anchorX: root.anchorX
            onCloseFinished: root.handleMenuClosed()
        }
    }

    IpcHandler {
        target: "volume"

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

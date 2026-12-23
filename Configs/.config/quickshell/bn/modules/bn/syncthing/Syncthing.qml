import qs.modules.bn.syncthing
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool open: false
    property bool pendingOpen: false

    function show() {
        if (root.open) {
            if (!panelLoader.item) {
                // Stale open state after a destroyed panel: recreate it.
                root.open = false;
                reopenTimer.restart();
                return;
            }
            // A close animation may still be running; reopen when it ends.
            if (panelLoader.item.closing) root.pendingOpen = true;
            return;
        }
        root.open = true;
    }

    function close() {
        if (panelLoader.item) panelLoader.item.requestClose();
        else root.open = false;
    }

    function toggle() {
        if (root.open) root.close();
        else root.show();
    }

    function handleClosed() {
        root.open = false;
        if (root.pendingOpen) {
            root.pendingOpen = false;
            root.show();
        }
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: SyncthingPanel {
            onCloseFinished: root.handleClosed()
        }
    }

    Timer {
        id: reopenTimer
        interval: 30
        onTriggered: root.show()
    }

    IpcHandler {
        target: "syncthing"

        function toggle(): void {
            root.toggle();
        }

        function show(): void {
            root.show();
        }

        function hide(): void {
            root.close();
        }
    }
}

import qs.modules.bn.clipboard
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool open: false

    function openPanel() {
        if (root.open) return;
        root.open = true;
        Cliphist.refresh();
    }

    function close() {
        if (panelLoader.item) panelLoader.item.requestClose();
        else root.open = false;
    }

    function toggle() {
        if (root.open) root.close();
        else root.openPanel();
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: ClipboardPanel {
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.toggle();
        }

        function showPanel(): void {
            root.openPanel();
        }

        function hidePanel(): void {
            root.close();
        }
    }
}

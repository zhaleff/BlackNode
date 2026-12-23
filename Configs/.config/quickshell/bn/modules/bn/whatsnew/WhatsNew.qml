import qs.modules.bn.whatsnew
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool open: false

    function show() {
        if (root.open) return;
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

    function refresh() {
        if (root.open && panelLoader.item) panelLoader.item.triggerReload();
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: WhatsNewPanel {
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "whatsnew"

        function toggle(): void {
            root.toggle();
        }

        function show(): void {
            root.show();
        }

        function hide(): void {
            root.close();
        }

        function refresh(): void {
            root.refresh();
        }
    }
}

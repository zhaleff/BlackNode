import qs.modules.bn.launcher
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Launcher pill lifecycle. The panel only exists while open, so its exclusive
 * keyboard layer is released as soon as it closes.
 */
Scope {
    id: root

    property bool open: false
    property string initialQuery: ""

    function show(query) {
        if (root.open) return;
        root.initialQuery = query ?? "";
        root.open = true;
    }

    function close() {
        if (panelLoader.item) panelLoader.item.requestClose();
        else root.open = false;
    }

    function toggle() {
        if (root.open) root.close();
        else root.show("");
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: LauncherPanel {
            initialQuery: root.initialQuery
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle();
        }

        function showLauncher(): void {
            root.show("");
        }

        function hide(): void {
            root.close();
        }

        function open(query: string): void {
            root.show(query);
        }

        function commands(): void {
            root.show("/");
        }

        function session(): void {
            root.show("/session ");
        }
    }
}

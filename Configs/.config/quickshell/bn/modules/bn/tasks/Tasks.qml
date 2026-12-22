import qs.modules.bn.tasks
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool open: false

    // Force the Tasks singleton to exist at shell startup so its reminder
    // timer keeps running with the panel closed.
    Component.onCompleted: Tasks.checkReminders()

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

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: TasksPanel {
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "tasks"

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

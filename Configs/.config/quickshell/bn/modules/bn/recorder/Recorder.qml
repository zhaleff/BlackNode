import qs.modules.bn.recorder
import qs.services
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
        root.open = false;
    }

    function toggle() {
        if (root.open) root.close();
        else root.show();
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: RecorderToolbar {
            onDismiss: root.open = false
        }
    }

    IpcHandler {
        target: "recorder"

        function toggle(): void {
            root.toggle();
        }

        function show(): void {
            root.show();
        }

        function hide(): void {
            root.close();
        }

        function start(): void {
            RecorderService.startRecording();
        }

        function stop(): void {
            RecorderService.stopRecording();
        }
    }
}

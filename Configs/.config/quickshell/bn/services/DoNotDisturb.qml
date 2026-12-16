pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Dunst "do not disturb" state, toggled on demand (no polling).
 */
Singleton {
    id: root

    property bool paused: false
    signal toggled()

    function refresh() {
        checkProcess.running = true;
    }

    function toggle() {
        toggleProcess.running = true;
    }

    Component.onCompleted: root.refresh()

    Process {
        id: checkProcess
        command: ["dunstctl", "is-paused"]
        stdout: StdioCollector {
            onStreamFinished: root.paused = text.trim() === "true"
        }
    }

    Process {
        id: toggleProcess
        command: ["dunstctl", "set-paused", "toggle"]
        onExited: {
            root.refresh();
            root.toggled();
        }
    }
}

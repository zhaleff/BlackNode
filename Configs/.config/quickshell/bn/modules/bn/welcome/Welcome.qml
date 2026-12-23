import qs.modules.bn.welcome
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * First-run welcome. Shows once (a local flag outside the repo remembers it)
 * and stays available from the menu or IPC afterwards.
 */
Scope {
    id: root

    property bool open: false
    readonly property string seenFile: `${Directories.home}/.local/share/blacknode/onboarding.done`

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

    function markSeen() {
        Quickshell.execDetached(["mkdir", "-p", `${Directories.home}/.local/share/blacknode`]);
        Quickshell.execDetached(["touch", root.seenFile]);
    }

    Component.onCompleted: checkProc.running = true

    Process {
        id: checkProc
        command: ["test", "-f", root.seenFile]
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) return;
            firstRunTimer.start();
        }
    }

    Timer {
        id: firstRunTimer
        interval: 1600
        onTriggered: root.show()
    }

    Loader {
        id: panelLoader
        active: root.open
        sourceComponent: WelcomePanel {
            onCloseFinished: {
                root.markSeen();
                root.open = false;
            }
        }
    }

    IpcHandler {
        target: "welcome"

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

import qs.modules.bn.pomodoro
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool open: false

    // Keeps the singleton (and its running timer) alive with the panel closed.
    Component.onCompleted: Pomodoro.keepAlive()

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
        sourceComponent: PomodoroPanel {
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "pomodoro"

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
            Pomodoro.start();
        }

        function pause(): void {
            Pomodoro.pause();
        }

        function skip(): void {
            Pomodoro.skip();
        }

        function reset(): void {
            Pomodoro.reset();
        }
    }
}

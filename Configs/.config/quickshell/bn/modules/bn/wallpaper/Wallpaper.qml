import qs.modules.bn.wallpaper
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
        sourceComponent: WallpaperPanel {
            onCloseFinished: root.open = false
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            root.toggle();
        }

        function show(): void {
            root.show();
        }

        function hide(): void {
            root.close();
        }

        function random(): void {
            Wallpapers.random();
        }
    }
}

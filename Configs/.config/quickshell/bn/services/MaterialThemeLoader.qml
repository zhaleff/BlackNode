// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Watches the Matugen palette and pushes it into Appearance.m3colors.
 * Consumers keep binding to Appearance, so adding a token only needs a new
 * property there.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme() {
        themeFileView.reload();
    }

    function applyColors(fileContent) {
        let json;
        try {
            json = JSON.parse(fileContent);
        } catch (e) {
            return;
        }

        for (const key in json) {
            if (!json.hasOwnProperty(key)) continue;
            const camelCaseKey = key.replace(/_([a-z])/g, (g) => g[1].toUpperCase());
            const m3Key = `m3${camelCaseKey}`;
            if (m3Key in Appearance.m3colors)
                Appearance.m3colors[m3Key] = json[key];
        }

        Appearance.m3colors.darkmode = (Appearance.m3colors.m3background.hslLightness < 0.5);
    }

    Timer {
        id: delayedFileRead
        interval: 100
        repeat: false
        onTriggered: root.applyColors(themeFileView.text())
    }

    Timer {
        id: retryTimer
        interval: 2000
        repeat: true
        running: !themeFileView.loaded
        onTriggered: themeFileView.reload()
    }

    FileView {
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: {
            reload();
            delayedFileRead.start();
        }
        onLoadedChanged: {
            if (loaded)
                root.applyColors(text());
        }
        onLoadFailed: error => {}
    }

    IpcHandler {
        target: "theme"

        function reload(): void {
            root.reapplyTheme()
        }
    }
}

// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtCore

Singleton {
    function trimFileProtocol(path) {
        return String(path).replace(/^file:\/\//, "");
    }

    readonly property string home: trimFileProtocol(StandardPaths.standardLocations(StandardPaths.HomeLocation)[0])
    readonly property string config: trimFileProtocol(StandardPaths.standardLocations(StandardPaths.ConfigLocation)[0])
    readonly property string state: trimFileProtocol(StandardPaths.standardLocations(StandardPaths.StateLocation)[0])
    readonly property string cache: trimFileProtocol(StandardPaths.standardLocations(StandardPaths.CacheLocation)[0])

    // Matugen writes the Material 3 palette here (same convention as Quickshell).
    readonly property string generatedMaterialThemePath: `${state}/user/generated/colors.json`
}

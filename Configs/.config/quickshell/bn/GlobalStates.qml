// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root
    property bool osdVolumeOpen: false
    property bool screenshotOpen: false
    property string privacyIcon: ""
    property string privacyText: ""
}

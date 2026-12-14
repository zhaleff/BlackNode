// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton

import QtQuick
import Quickshell

/**
 * Minimal configuration store. Every option used by the shell lives here so
 * new modules can be added without touching the rest of the tree.
 */
Singleton {
    id: root
    property bool ready: true

    property QtObject options: QtObject {
        property QtObject osd: QtObject {
            property int timeout: 1000
            property int margin: 48
        }
        property QtObject screenCorners: QtObject {
            property int regionWidth: 250
            property int regionHeight: 8
        }
        property QtObject bar: QtObject {
            property bool bottom: false
        }
        property QtObject appearance: QtObject {
            property QtObject fonts: QtObject {
                property string main: "Google Sans Flex"
                property string numbers: "Google Sans Flex"
            }
        }
        property QtObject audio: QtObject {
            property QtObject protection: QtObject {
                property bool enable: true
                property int maxAllowed: 150
                property int maxAllowedIncrease: 30
            }
        }
        property QtObject light: QtObject {
            property QtObject antiFlashbang: QtObject {
                property bool enable: false
            }
        }
    }
}

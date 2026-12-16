pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/blacknode";
    }

    property var layoutCodes: []
    property var layoutNames: ({})
    property int currentIndex: 0
    property string activeKeymap: ""

    readonly property int count: layoutCodes.length
    readonly property string currentCode: count > 0
        ? layoutCodes[((currentIndex % count) + count) % count]
        : ""
    readonly property string currentName: {
        if (currentCode.length > 0 && layoutNames[currentCode]) return layoutNames[currentCode];
        const cleaned = root.cleanKeymap(activeKeymap);
        if (cleaned.length > 0) return cleaned;
        return currentCode.length > 0 ? currentCode.toUpperCase() : "Keyboard";
    }

    function cleanKeymap(keymap) {
        return (keymap || "").replace(/\s*\(.*\)\s*$/, "").trim();
    }

    function cycle() {
        if (count === 0) return;
        currentIndex = (currentIndex + 1) % count;
        switchProcess.command = ["hyprctl", "switchxkblayout", "all", String(currentIndex)];
        switchProcess.running = true;
    }

    function refresh() {
        layoutsProcess.running = true;
        devicesProcess.running = true;
    }

    Component.onCompleted: root.refresh()

    FileView {
        id: configFile
        path: root.configDir + "/keyboard.json"

        onTextChanged: {
            try {
                const parsed = JSON.parse(text);
                root.layoutNames = parsed.names ?? {};
            } catch (e) {
                root.layoutNames = {};
            }
        }
    }

    Process {
        id: layoutsProcess
        command: ["hyprctl", "getoption", "input:kb_layout", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const raw = JSON.parse(text).str ?? "";
                    root.layoutCodes = raw.split(",").map(code => code.trim()).filter(code => code.length > 0);
                } catch (e) {
                    root.layoutCodes = [];
                }
            }
        }
    }

    Process {
        id: devicesProcess
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? [];
                    const keyboard = keyboards.find(k => k.active_layout_index !== undefined);
                    if (!keyboard) return;
                    root.currentIndex = keyboard.active_layout_index ?? 0;
                    root.activeKeymap = keyboard.active_keymap ?? "";
                } catch (e) {}
            }
        }
    }

    Process {
        id: switchProcess
        onExited: root.refresh()
    }
}

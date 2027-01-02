// Command tree for the Launcher pill. Prefixes "/" and ";" select this tree;
// typing a command name descends into the matching children and the UI renders
// only the resolved level. Actions are argv arrays executed detached.

function ipc(qsDir, target, method, ...args) {
    return ["qs", "-p", qsDir, "ipc", "call", target, method, ...args.map(String)];
}

function buildTree(qsDir) {
    const ipcCmd = (target, method, ...args) => ipc(qsDir, target, method, ...args);
    const deviceLayout = index =>
        ["bash", "-lc",
            "DEV=$(hyprctl devices -j | jq -r '.keyboards[] | select(.main == true) | .name'); hyprctl switchxkblayout \"$DEV\" " + index];

    return [
        {
            name: "audio",
            title: "Audio",
            subtitle: "Output and microphone",
            icon: "volume_up",
            children: [
                {
                    name: "mute",
                    title: "Toggle mute",
                    subtitle: "Speakers",
                    icon: "volume_off",
                    action: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
                },
                {
                    name: "mic",
                    title: "Toggle mic mute",
                    subtitle: "Microphone",
                    icon: "mic_off",
                    action: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
                },
                {
                    name: "mixer",
                    title: "Audio mixer",
                    subtitle: "Pavucontrol",
                    icon: "tune",
                    action: ["pavucontrol"]
                }
            ]
        },
        {
            name: "session",
            title: "Session",
            subtitle: "Lock, suspend or power off",
            icon: "power_settings_new",
            children: [
                {
                    name: "lock",
                    title: "Lock",
                    subtitle: "Lock the screen",
                    icon: "lock",
                    action: ["bash", "-lc",
                        "if [ -x /usr/bin/betterlockscreen ]; then betterlockscreen -l; elif [ -x /usr/bin/hyprlock ]; then hyprlock; fi"]
                },
                {
                    name: "suspend",
                    title: "Suspend",
                    subtitle: "Sleep the computer",
                    icon: "bedtime",
                    confirm: "Suspend the computer?",
                    action: ["systemctl", "suspend"]
                },
                {
                    name: "logout",
                    title: "Log out",
                    subtitle: "Close the Hyprland session",
                    icon: "logout",
                    confirm: "Log out of Hyprland?",
                    action: ["hyprctl", "dispatch", "exit"]
                },
                {
                    name: "reboot",
                    title: "Reboot",
                    subtitle: "Restart the computer",
                    icon: "restart_alt",
                    confirm: "Reboot the computer?",
                    action: ["systemctl", "reboot"]
                },
                {
                    name: "poweroff",
                    title: "Shut down",
                    subtitle: "Power off the computer",
                    icon: "power_settings_new",
                    confirm: "Shut down the computer?",
                    action: ["systemctl", "poweroff"]
                }
            ]
        },
        {
            name: "reload",
            title: "Reload",
            subtitle: "Restart desktop components",
            icon: "refresh",
            children: [
                {
                    name: "waybar",
                    title: "Waybar",
                    subtitle: "Restart the bar",
                    icon: "refresh",
                    action: ["bash", "-lc", "pkill -x waybar; sleep 0.3; waybar >/tmp/waybar.log 2>&1 & disown"]
                },
                {
                    name: "hyprland",
                    title: "Hyprland",
                    subtitle: "Reload window manager config",
                    icon: "refresh",
                    action: ["hyprctl", "reload"]
                },
                {
                    name: "dunst",
                    title: "Notifications",
                    subtitle: "Restart Dunst",
                    icon: "notifications",
                    action: ["bash", "-lc", "pkill -x dunst; sleep 0.3; dunst & disown"]
                },
                {
                    name: "shell",
                    title: "Shell",
                    subtitle: "Reload Quickshell",
                    icon: "refresh",
                    action: ["touch", String(qsDir).replace(/\/+$/, "") + "/shell.qml"]
                }
            ]
        },
        {
            name: "keyboard",
            title: "Keyboard layout",
            subtitle: "Switch input layout",
            icon: "keyboard",
            children: [
                {
                    name: "english",
                    title: "English",
                    subtitle: "Switch to English",
                    icon: "language",
                    action: deviceLayout(0)
                },
                {
                    name: "spanish",
                    title: "Español",
                    subtitle: "Switch to Spanish",
                    icon: "language",
                    action: deviceLayout(1)
                }
            ]
        },
        {
            name: "screenshots",
            title: "Screenshots",
            subtitle: "Capture the screen",
            icon: "screenshot_monitor",
            children: [
                {
                    name: "region",
                    title: "Region",
                    subtitle: "Select an area to capture",
                    icon: "crop",
                    action: ipcCmd("screenshot", "region")
                },
                {
                    name: "screen",
                    title: "Full screen",
                    subtitle: "Capture the whole screen",
                    icon: "screenshot_monitor",
                    action: ipcCmd("screenshot", "screenshot")
                }
            ]
        },
        {
            name: "bluetooth",
            title: "Bluetooth",
            subtitle: "Open Bluetooth panel",
            icon: "bluetooth",
            action: ipcCmd("bluetooth", "toggle")
        },
        {
            name: "wifi",
            title: "WiFi",
            subtitle: "Open WiFi panel",
            icon: "wifi",
            action: ipcCmd("wifi", "toggle")
        },
        {
            name: "notifications",
            title: "Notifications",
            subtitle: "Open notification history",
            icon: "notifications",
            action: ipcCmd("notifications", "toggle")
        },
        {
            name: "wallpaper",
            title: "Wallpaper",
            subtitle: "Open wallpaper panel",
            icon: "wallpaper",
            action: ipcCmd("wallpaper", "toggle")
        },
        {
            name: "clipboard",
            title: "Clipboard",
            subtitle: "Open clipboard history",
            icon: "content_paste",
            action: ipcCmd("clipboard", "toggle")
        },
        {
            name: "music",
            title: "Music",
            subtitle: "Open music panel",
            icon: "music_note",
            action: ipcCmd("music", "toggle")
        },
        {
            name: "tasks",
            title: "Tasks",
            subtitle: "Open tasks",
            icon: "task_alt",
            action: ipcCmd("tasks", "toggle")
        },
        {
            name: "calendar",
            title: "Calendar",
            subtitle: "Open calendar",
            icon: "calendar_month",
            action: ipcCmd("calendar", "toggle")
        },
        {
            name: "pomodoro",
            title: "Pomodoro",
            subtitle: "Open timer",
            icon: "timer",
            action: ipcCmd("pomodoro", "toggle")
        },
        {
            name: "displays",
            title: "Displays",
            subtitle: "Open display settings",
            icon: "monitor",
            action: ipcCmd("displays", "toggle")
        },
        {
            name: "workspaces",
            title: "Workspaces",
            subtitle: "Open workspace overview",
            icon: "grid_view",
            action: ipcCmd("workspaces", "toggle")
        },
        {
            name: "whatsnew",
            title: "What's New",
            subtitle: "Open release notes",
            icon: "campaign",
            action: ipcCmd("whatsnew", "toggle")
        },
        {
            name: "syncthing",
            title: "Syncthing",
            subtitle: "Open Syncthing panel",
            icon: "sync",
            action: ipcCmd("syncthing", "toggle")
        },
        {
            name: "storage",
            title: "Storage",
            subtitle: "Open USB and drives",
            icon: "usb",
            action: ipcCmd("usb", "toggle")
        },
        {
            name: "awake",
            title: "Stay awake",
            subtitle: "Keep the session awake like Waybar",
            icon: "coffee",
            children: [
                {
                    name: "toggle",
                    title: "Toggle stay awake",
                    subtitle: "Same action as Waybar right click",
                    icon: "power_settings_new",
                    action: ipcCmd("idleguard", "toggleInhibit")
                },
                {
                    name: "15m",
                    title: "15 minutes",
                    subtitle: "Stay awake for 15 minutes",
                    icon: "timer",
                    action: ipcCmd("idleguard", "setInhibit", 900)
                },
                {
                    name: "30m",
                    title: "30 minutes",
                    subtitle: "Stay awake for 30 minutes",
                    icon: "timer",
                    action: ipcCmd("idleguard", "setInhibit", 1800)
                },
                {
                    name: "1h",
                    title: "1 hour",
                    subtitle: "Stay awake for 1 hour",
                    icon: "timer",
                    action: ipcCmd("idleguard", "setInhibit", 3600)
                },
                {
                    name: "inf",
                    title: "Indefinitely",
                    subtitle: "Stay awake until turned off",
                    icon: "all_inclusive",
                    action: ipcCmd("idleguard", "stayAwake")
                },
                {
                    name: "off",
                    title: "Off",
                    subtitle: "Use normal idle timers",
                    icon: "schedule",
                    action: ipcCmd("idleguard", "cancelStayAwake")
                }
            ]
        },
        {
            name: "night",
            title: "Night light",
            subtitle: "Warm screen and temperature presets",
            icon: "bedtime",
            children: [
                {
                    name: "toggle",
                    title: "Toggle night light",
                    subtitle: "Turn warm screen on or off",
                    icon: "nightlight",
                    action: ipcCmd("night", "toggle")
                },
                {
                    name: "2700",
                    title: "Warm · 2700K",
                    subtitle: "Deep amber for late night",
                    icon: "bedtime",
                    action: ipcCmd("night", "setTemperature", 2700)
                },
                {
                    name: "3500",
                    title: "Cozy · 3500K",
                    subtitle: "Warm indoor evening",
                    icon: "nightlight",
                    action: ipcCmd("night", "setTemperature", 3500)
                },
                {
                    name: "4500",
                    title: "Soft · 4500K",
                    subtitle: "Gentle evening tone",
                    icon: "wb_twilight",
                    action: ipcCmd("night", "setTemperature", 4500)
                },
                {
                    name: "5500",
                    title: "Neutral · 5500K",
                    subtitle: "Subtle neutral warmth",
                    icon: "wb_sunny",
                    action: ipcCmd("night", "setTemperature", 5500)
                },
                {
                    name: "off",
                    title: "Turn off",
                    subtitle: "Reset to daylight temperature",
                    icon: "light_mode",
                    action: ipcCmd("night", "off")
                }
            ]
        },
        {
            name: "record",
            title: "Quick Record",
            subtitle: "Start or stop recording",
            icon: "fiber_manual_record",
            action: ipcCmd("recorder", "toggle")
        },
        {
            name: "bookmark",
            aliases: ["bookmarks"],
            title: "Bookmarks",
            subtitle: "Manage saved URLs",
            icon: "bookmark",
            children: [
                {
                    name: "add",
                    title: "Add bookmark",
                    subtitle: "Save a URL and optional name",
                    icon: "bookmark_add",
                    dynamic: "bookmarkAdd"
                },
                {
                    name: "open",
                    title: "Open bookmark",
                    subtitle: "Open a saved URL in your browser",
                    icon: "open_in_browser",
                    dynamic: "bookmarkOpen"
                },
                {
                    name: "remove",
                    title: "Remove bookmark",
                    subtitle: "Delete a saved URL",
                    icon: "delete",
                    dynamic: "bookmarkRemove"
                }
            ]
        },
    ];
}

// Resolve the text after the prefix into the list of options at the current
// level. Exact command names with children descend; partial tokens filter.
function resolve(body, tree) {
    const cleanBody = String(body ?? "").trim();
    if (cleanBody.length === 0) return { path: [], results: tree };
    const tokens = cleanBody.toLowerCase().split(/\s+/).filter(Boolean);
    const path = [];
    let current = tree;

    for (let i = 0; i < tokens.length; i++) {
        const token = tokens[i];
        const aliases = node => node.aliases ?? [];
        const exact = current.find(node => node.name === token || aliases(node).includes(token));
        if (exact && exact.children && exact.children.length > 0) {
            path.push(exact.name);
            current = exact.children;
            continue;
        }

        const rest = tokens.slice(i).join(" ");
        const starts = current.filter(node =>
            node.name.startsWith(token)
            || aliases(node).some(alias => alias.startsWith(token))
            || node.title.toLowerCase().split(/\s+/).some(word => word.startsWith(token)));
        const results = starts.length > 0
            ? starts
            : current.filter(node =>
                node.name.includes(token) || node.title.toLowerCase().includes(rest));
        return { path, results };
    }

    return { path, results: current };
}

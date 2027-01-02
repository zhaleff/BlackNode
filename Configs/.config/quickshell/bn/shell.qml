//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.


import "modules/common"
import "services"

import QtQuick
import Quickshell
import qs.modules.bn.bluetooth
import qs.modules.bn.calendar
import qs.modules.bn.clipboard
import qs.modules.bn.displays
import qs.modules.bn.idleGuard
import qs.modules.bn.launcher
import qs.modules.bn.music
import qs.modules.bn.notifications
import qs.modules.bn.onScreenDisplay
import qs.modules.bn.polkit
import qs.modules.bn.pomodoro
import qs.modules.bn.recorder
import qs.modules.bn.screenCorners
import qs.modules.bn.screenshot
import qs.modules.bn.syncthing
import qs.modules.bn.tasks
import qs.modules.bn.usb
import qs.modules.bn.volume
import qs.modules.bn.wallpaper
import qs.modules.bn.wifi
import qs.modules.bn.weather
import qs.modules.bn.welcome
import qs.modules.bn.whatsnew
import qs.modules.bn.workspaces

ShellRoot {
    id: root

    OnScreenDisplay {}
    NotificationHistory {}
    Bluetooth {}
    Music {}
    Clipboard {}
    Calendar {}
    Displays {}
    IdleGuard {}
    Launcher {}
    ScreenCorners {}
    Polkit {}
    Pomodoro {}
    Recorder {}
    Screenshot {}
    Syncthing {}
    Tasks {}
    Usb {}
    Volume {}
    Wallpaper {}
    Wifi {}
    Weather {}
    Welcome {}
    WhatsNew {}
    Workspaces {}

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme();
        Hyprsunset.load();
    }
}

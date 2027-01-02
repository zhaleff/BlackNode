// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property string protectionMessage: ""

    // Eagerly create the layout singleton so the first toggle has data loaded.
    Component.onCompleted: KeyboardLayout.refresh()
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    property string currentIndicator: "volume"
    property var indicators: [
        {
            id: "volume",
            sourceUrl: "indicators/VolumeIndicator.qml"
        },
        {
            id: "brightness",
            sourceUrl: "indicators/BrightnessIndicator.qml"
        },
        {
            id: "gamma",
            sourceUrl: "indicators/GammaIndicator.qml"
        },
        {
            id: "night",
            sourceUrl: "indicators/NightIndicator.qml"
        },
        {
            id: "layout",
            sourceUrl: "indicators/LayoutIndicator.qml"
        },
        {
            id: "dnd",
            sourceUrl: "indicators/DndIndicator.qml"
        },
        {
            id: "battery",
            sourceUrl: "indicators/BatteryIndicator.qml"
        },
        {
            id: "privacy",
            sourceUrl: "indicators/PrivacyIndicator.qml"
        },
        {
            id: "bluetooth",
            sourceUrl: "indicators/BluetoothIndicator.qml"
        },
    ]

    function triggerOsd(duration) {
        GlobalStates.osdVolumeOpen = true;
        osdTimeout.interval = duration ?? Config.options.osd.timeout;
        osdTimeout.restart();
    }

    function triggerBatteryOsd() {
        root.currentIndicator = "battery";
        root.triggerOsd(8000);
    }

    function triggerPrivacyOsd(icon, text) {
        GlobalStates.privacyIcon = icon;
        GlobalStates.privacyText = text;
        root.currentIndicator = "privacy";
        root.triggerOsd(2500);
    }

    function triggerLayout() {
        root.currentIndicator = "layout";
        root.triggerOsd();
    }

    function triggerBluetoothOsd() {
        root.currentIndicator = "bluetooth";
        root.triggerOsd(3000);
    }

    Timer {
        id: osdTimeout
        interval: Config.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            GlobalStates.osdVolumeOpen = false;
            root.protectionMessage = "";
        }
    }

    Connections {
        target: DoNotDisturb
        function onToggled() {
            root.currentIndicator = "dnd";
            root.triggerOsd();
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "brightness";
            root.triggerOsd();
        }
    }

    Connections {
        target: Hyprsunset
        function onGammaChangeAttempt() {
            root.protectionMessage = "";
            root.currentIndicator = "gamma";
            root.triggerOsd();
        }
        function onTemperatureChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "night";
            root.triggerOsd();
        }
    }

    Connections {
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
        function onMutedChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Connections {
        target: Bluetooth
        function onNotified() {
            root.triggerBluetoothOsd();
        }
    }

    Connections {
        target: Battery
        function onBatteryAlert(kind) {
            root.protectionMessage = "";
            root.triggerBatteryOsd();
        }
    }

    Connections {
        target: Audio
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Loader {
        id: osdLoader
        active: GlobalStates.osdVolumeOpen

        sourceComponent: PanelWindow {
            id: osdRoot
            color: "transparent"

            Connections {
                target: root
                function onFocusedScreenChanged() {
                    osdRoot.screen = root.focusedScreen;
                }
            }

            WlrLayershell.namespace: "quickshell:onScreenDisplay"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors {
                top: !Config.options.bar.bottom
                bottom: Config.options.bar.bottom
            }
            mask: Region {
                item: osdValuesWrapper
            }

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            margins {
                top: Config.options.osd.margin
                bottom: Config.options.osd.margin
            }

            implicitWidth: columnLayout.implicitWidth
            implicitHeight: columnLayout.implicitHeight
            visible: osdLoader.active

            ColumnLayout {
                id: columnLayout
                anchors.horizontalCenter: parent.horizontalCenter

                Item {
                    id: osdValuesWrapper
                    implicitHeight: contentColumnLayout.implicitHeight
                    implicitWidth: contentColumnLayout.implicitWidth
                    clip: true

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: osdTimeout.stop()
                        onExited: osdTimeout.restart()
                        onClicked: GlobalStates.osdVolumeOpen = false
                    }

                    Column {
                        id: contentColumnLayout
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 0

                        Loader {
                            id: osdIndicatorLoader
                            source: root.indicators.find(i => i.id === root.currentIndicator)?.sourceUrl
                        }

                        Item {
                            id: protectionMessageWrapper
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitHeight: protectionMessageBackground.implicitHeight
                            implicitWidth: protectionMessageBackground.implicitWidth
                            opacity: root.protectionMessage !== "" ? 1 : 0

                            Rectangle {
                                id: protectionMessageBackground
                                anchors.centerIn: parent
                                color: Appearance.m3colors.m3error
                                property real padding: 10
                                implicitHeight: protectionMessageRowLayout.implicitHeight + padding * 2
                                implicitWidth: protectionMessageRowLayout.implicitWidth + padding * 2
                                radius: Appearance.rounding.normal

                                RowLayout {
                                    id: protectionMessageRowLayout
                                    anchors.centerIn: parent
                                    MaterialSymbol {
                                        id: protectionMessageIcon
                                        text: "dangerous"
                                        iconSize: Appearance.font.pixelSize.hugeass
                                        color: Appearance.m3colors.m3onError
                                    }
                                    StyledText {
                                        id: protectionMessageTextWidget
                                        horizontalAlignment: Text.AlignHCenter
                                        color: Appearance.m3colors.m3onError
                                        wrapMode: Text.Wrap
                                        text: root.protectionMessage
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "dnd"

        function toggle() {
            DoNotDisturb.toggle();
        }

        function show() {
            root.currentIndicator = "dnd";
            root.triggerOsd();
        }
    }

    IpcHandler {
        target: "layout"

        function toggle() {
            KeyboardLayout.cycle();
            root.triggerLayout();
        }

        function show() {
            root.triggerLayout();
        }
    }

    IpcHandler {
        target: "battery"

        function trigger() {
            root.triggerBatteryOsd();
        }
    }

    IpcHandler {
        target: "privacy"

        function camera(state: string) {
            root.triggerPrivacyOsd(state === "on" ? "videocam" : "videocam_off",
                state === "on" ? "Camera in use" : "Camera released");
        }

        function microphone(state: string) {
            root.triggerPrivacyOsd(state === "on" ? "mic" : "mic_off",
                state === "on" ? "Microphone in use" : "Microphone released");
        }
    }

    IpcHandler {
        target: "night"

        function toggle(): void {
            Hyprsunset.toggleTemperature();
        }

        function on(): void {
            Hyprsunset.toggleTemperature(true);
        }

        function off(): void {
            Hyprsunset.toggleTemperature(false);
        }

        function setTemperature(kelvin: int): void {
            Hyprsunset.setTemperature(kelvin);
        }

        function setGamma(percent: int): void {
            Hyprsunset.setGamma(percent);
        }
    }

    IpcHandler {
        target: "osdVolume"

        function trigger() {
            root.triggerOsd();
        }

        function hide() {
            GlobalStates.osdVolumeOpen = false;
        }

        function toggle() {
            GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen;
        }
    }

    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"
        onPressed: root.triggerOsd()
    }

    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"
        onPressed: GlobalStates.osdVolumeOpen = false
    }
}

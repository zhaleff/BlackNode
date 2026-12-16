// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

/**
 * Default Pipewire audio sink wrapper.
 */
Singleton {
    id: root

    property bool ready: Pipewire.defaultAudioSink?.ready ?? false
    property PwNode sink: Pipewire.defaultAudioSink
    readonly property real hardMaxValue: 2.00
    property real value: sink?.audio.volume ?? 0

    signal sinkProtectionTriggered(string reason)

    function toggleMute() {
        Audio.sink.audio.muted = !Audio.sink.audio.muted
    }

    function incrementVolume() {
        const currentVolume = Audio.value;
        const step = currentVolume < 0.1 ? 0.01 : 0.02;
        Audio.sink.audio.volume = Math.min(1, Audio.sink.audio.volume + step);
    }

    function decrementVolume() {
        const currentVolume = Audio.value;
        const step = currentVolume < 0.1 ? 0.01 : 0.02;
        Audio.sink.audio.volume -= step;
    }

    PwObjectTracker {
        objects: [sink]
    }

    IpcHandler {
        target: "audio"

        function increment() {
            Audio.incrementVolume()
        }

        function decrement() {
            Audio.decrementVolume()
        }

        function mute() {
            Audio.toggleMute()
        }
    }

    Connections { // Protection against sudden volume changes
        target: sink?.audio ?? null
        property bool lastReady: false
        property real lastVolume: 0

        property int lastSinkId: -1

        function onVolumeChanged() {
            if (!root.ready) return;
            // A new sink has its own volume: never compare it against the previous one.
            const sinkId = root.sink?.id ?? -1;
            if (sinkId !== lastSinkId) {
                lastSinkId = sinkId;
                lastReady = false;
                lastVolume = 0;
            }
            if (!Config.options.audio.protection.enable) return;
            const newVolume = sink.audio.volume;
            if (isNaN(newVolume) || newVolume === undefined || newVolume === null) {
                lastReady = false;
                lastVolume = 0;
                return;
            }
            if (!lastReady) {
                lastVolume = newVolume;
                lastReady = true;
                return;
            }
            const maxAllowedIncrease = Config.options.audio.protection.maxAllowedIncrease / 100;
            const maxAllowed = Config.options.audio.protection.maxAllowed / 100;

            if (newVolume - lastVolume > maxAllowedIncrease) {
                sink.audio.volume = lastVolume;
                root.sinkProtectionTriggered("Illegal increment");
            } else if (newVolume > maxAllowed || newVolume > root.hardMaxValue) {
                root.sinkProtectionTriggered("Exceeded max allowed");
                sink.audio.volume = Math.min(lastVolume, maxAllowed);
            }
            lastVolume = sink.audio.volume;
        }
    }
}

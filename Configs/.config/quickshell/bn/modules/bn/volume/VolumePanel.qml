import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Compact volume widget under the Waybar WirePlumber module: mute toggle,
 * current level and one M3E slider. Escape or an outside click closes it.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property real anchorX: -1
    property bool ready: false
    property bool closing: false

    readonly property int surfaceWidth: 332
    readonly property real volume: Math.max(0, Math.min(1, Audio.sink?.audio.volume ?? 0))
    readonly property bool muted: Audio.sink?.audio.muted ?? false
    readonly property int percent: Math.round(root.volume * 100)
    readonly property real horizontalOffset: {
        if (root.anchorX < 0) return 0;
        const half = root.surfaceWidth / 2;
        const desired = Math.max(16 + half, Math.min(root.width - 16 - half, root.anchorX));
        return desired - root.width / 2;
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:volume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.requestClose();
                event.accepted = true;
            }
        }
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            keyCatcher.forceActiveFocus();
        }
    }

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: root.surfaceWidth
        surfaceHeight: contentColumn.implicitHeight + 40
        surfaceRadius: 28
        surfaceColor: Appearance.m3colors.m3surface
        centerVertically: false
        topOffset: 52
        horizontalCenterOffset: root.horizontalOffset
        scrimOpacity: 0
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 42
                    points: 6
                    icon: root.muted || root.percent === 0
                        ? "volume_off"
                        : root.percent < 50 ? "volume_down" : "volume_up"
                    containerColor: root.muted
                        ? Appearance.m3colors.m3secondaryContainer
                        : Appearance.m3colors.m3primaryContainer
                    iconColor: root.muted
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onPrimaryContainer
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: "Volume"
                        font.pixelSize: 14
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.muted ? "Muted" : "Audio output"
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: `${root.percent}%`
                    font.pixelSize: 26
                    font.weight: 700
                    color: root.muted
                        ? Appearance.m3colors.m3onSurfaceVariant
                        : Appearance.m3colors.m3onSurface
                }
            }

            M3Slider {
                Layout.fillWidth: true
                value: root.muted ? 0 : root.volume
                leftText: "0"
                rightText: "100"
                onSeek: fraction => {
                    if (!Audio.sink) return;
                    Audio.sink.audio.muted = false;
                    Audio.sink.audio.volume = Math.max(0, Math.min(1, fraction));
                }
            }

            M3Button {
                Layout.fillWidth: true
                buttonHeight: 40
                variant: "tonal"
                icon: root.muted ? "volume_up" : "volume_off"
                label: root.muted ? "Unmute" : "Mute"
                onClicked: {
                    if (Audio.sink) Audio.sink.audio.muted = !Audio.sink.audio.muted;
                }
            }
        }
    }
}

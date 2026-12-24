import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false

    readonly property string cavaConfig: String(Qt.resolvedUrl("cava.conf")).replace("file://", "")
    readonly property real panelWidth: Math.min(width - 64, 800)
    readonly property real artSize: Math.min((root.panelWidth - 60) * 0.45, 200)

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(seconds));
        return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, "0")}`;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:music"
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

    PanelNavigation {
        id: navigation
        keyActions: ({
            [Qt.Key_Space]: () => Music.playPause(),
            [Qt.Key_Left]: () => Music.seekByTime(-5),
            [Qt.Key_Right]: () => Music.seekByTime(5),
            [Qt.Key_Up]: () => Music.changeVolume(0.05),
            [Qt.Key_Down]: () => Music.changeVolume(-0.05),
            [Qt.Key_M]: () => Music.toggleMute(),
            [Qt.Key_S]: () => Music.toggleShuffle(),
            [Qt.Key_R]: () => Music.cycleLoop()
        })
        onCloseRequested: root.requestClose()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (navigation.handleKey(event)) event.accepted = true;
        }
    }

    Component.onCompleted: {
        Music.active = true;
        readyTimer.start();
    }

    Component.onDestruction: Music.active = false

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
        surfaceWidth: root.panelWidth
        surfaceHeight: Math.min(parent.height - 80, 440)
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        RowLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 20

            ColumnLayout {
                id: leftColumn
                Layout.fillWidth: false
                Layout.preferredWidth: (root.panelWidth - 60) * 0.45
                Layout.fillHeight: true
                spacing: 10

                AlbumVisualizer {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: root.artSize
                    Layout.preferredHeight: root.artSize
                    cavaConfig: root.cavaConfig
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Music.title.length > 0 ? Music.title : "Nothing playing"
                        textFormat: Text.PlainText
                        font.pixelSize: 20
                        font.weight: 700
                        elide: Text.ElideRight
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        visible: Music.artist.length > 0
                        text: Music.artist
                        textFormat: Text.PlainText
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                M3Slider {
                    Layout.fillWidth: true
                    value: Music.progress
                    leftText: root.formatTime(Music.elapsed)
                    rightText: root.formatTime(Music.length)
                    onSeek: fraction => Music.seekTo(fraction)
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    M3IconButton {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 76
                        implicitHeight: 55
                        iconSize: 24
                        icon: "skip_previous"
                        variant: "filled"
                        label: "Previous track"
                        enabled: Music.available
                        onClicked: Music.previous()
                    }

                    M3IconButton {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 76
                        implicitHeight: 55
                        iconSize: 26
                        icon: Music.isPlaying ? "pause" : "play_arrow"
                        variant: Music.isPlaying ? "filledTertiary" : "filled"
                        label: Music.isPlaying ? "Pause" : "Play"
                        enabled: Music.available
                        onClicked: Music.playPause()
                    }

                    M3IconButton {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 76
                        implicitHeight: 55
                        iconSize: 24
                        icon: "skip_next"
                        variant: "filled"
                        label: "Next track"
                        enabled: Music.available
                        onClicked: Music.next()
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                LyricsViewer {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }

        M3IconButton {
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 20
                rightMargin: 20
            }
            z: 10
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 18
            icon: "close"
            label: "Close music"
            onClicked: root.requestClose()
        }
    }
}

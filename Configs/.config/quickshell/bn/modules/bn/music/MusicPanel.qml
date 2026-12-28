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
    readonly property real panelWidth: Math.min(width - 64, 940)
    readonly property real artSize: 220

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
        surfaceHeight: Math.min(parent.height - 72, 560)
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            // Compact source header: cookie badge + active MPRIS player.
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 32
                    points: 6
                    icon: "music_note"
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    StyledText {
                        text: Music.identity.length > 0 ? Music.identity : "Music"
                        font.pixelSize: 14
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        visible: Music.album.length > 0
                        text: Music.album
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                Item { Layout.fillWidth: true }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 20
                    icon: "close"
                    label: "Close music"
                    onClicked: root.requestClose()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                M3Card {
                    id: playerCard
                    Layout.fillWidth: false
                    Layout.preferredWidth: (root.panelWidth - 56) * 0.44
                    Layout.fillHeight: true
                    padding: 24
                    radius: 28
                    color: Appearance.m3colors.m3surfaceContainer

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 14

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
                            spacing: 6

                            M3IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 40
                                implicitHeight: 40
                                iconSize: 20
                                icon: "shuffle"
                                variant: Music.shuffle ? "tonal" : "standard"
                                label: Music.shuffle ? "Shuffle on" : "Shuffle off"
                                enabled: Music.available
                                onClicked: Music.toggleShuffle()
                            }

                            M3IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 46
                                implicitHeight: 44
                                iconSize: 22
                                icon: "skip_previous"
                                variant: "tonal"
                                label: "Previous track"
                                enabled: Music.available
                                onClicked: Music.previous()
                            }

                            M3IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: Music.isPlaying ? 72 : 64
                                implicitHeight: 64
                                iconSize: 30
                                icon: Music.isPlaying ? "pause" : "play_arrow"
                                variant: Music.isPlaying ? "filledTertiary" : "filled"
                                radius: Music.isPlaying ? 22 : 32
                                label: Music.isPlaying ? "Pause" : "Play"
                                enabled: Music.available
                                onClicked: Music.playPause()

                                Behavior on radius {
                                    NumberAnimation {
                                        duration: 260
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.animationCurves.microBounce
                                    }
                                }
                                Behavior on implicitWidth {
                                    NumberAnimation {
                                        duration: 260
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.animationCurves.microBounce
                                    }
                                }
                            }

                            M3IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 46
                                implicitHeight: 44
                                iconSize: 22
                                icon: "skip_next"
                                variant: "tonal"
                                label: "Next track"
                                enabled: Music.available
                                onClicked: Music.next()
                            }

                            M3IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 40
                                implicitHeight: 40
                                iconSize: 20
                                icon: Music.loopTrack ? "repeat_one" : "repeat"
                                variant: Music.looping ? "tonal" : "standard"
                                label: Music.loopTrack
                                    ? "Repeat one"
                                    : Music.looping ? "Repeat all" : "Repeat off"
                                enabled: Music.available
                                onClicked: Music.cycleLoop()
                            }
                        }
                    }
                }

                M3Card {
                    id: lyricsCard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    padding: 20
                    radius: 28
                    color: Appearance.m3colors.m3surfaceContainer

                    LyricsViewer {
                        anchors.fill: parent
                    }
                }
            }
        }
    }
}

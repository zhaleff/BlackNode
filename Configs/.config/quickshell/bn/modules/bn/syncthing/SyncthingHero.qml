import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Global Syncthing state: cookie orb, summary chips, activity feedback and
// the primary pause-all action.
M3Card {
    id: hero

    padding: 18
    property bool compact: false
    property bool rescanning: false

    signal rescanRequested()

    readonly property string state: Syncthing.state
    readonly property bool paused: Syncthing.paused
    readonly property bool syncing: Syncthing.state === "syncing"
    readonly property color accent: {
        if (state === "error" || state === "disconnected") return Appearance.m3colors.m3error;
        if (state === "syncing") return Appearance.m3colors.m3primary;
        if (state === "paused") return Appearance.m3colors.m3onSurfaceVariant;
        return Appearance.m3colors.m3tertiary;
    }
    readonly property color container: {
        if (state === "error" || state === "disconnected") return Appearance.m3colors.m3errorContainer;
        if (state === "syncing") return Appearance.m3colors.m3primaryContainer;
        if (state === "paused") return Appearance.m3colors.m3secondaryContainer;
        return Appearance.m3colors.m3surfaceContainerHighest;
    }
    readonly property string label: {
        if (!Syncthing.ok) return "Not reachable";
        if (paused) return "Paused";
        if (state === "error") return "Sync error";
        if (state === "syncing") return "Syncing";
        return "Idle";
    }
    readonly property string icon: {
        if (!Syncthing.ok) return "cloud_off";
        if (state === "error") return "error";
        if (paused) return "pause";
        if (state === "syncing") return "sync";
        return "cloud_done";
    }
    readonly property var chips: [
        { icon: "folder", text: `${Syncthing.folders.length} folder${Syncthing.folders.length === 1 ? "" : "s"}` },
        { icon: "devices", text: `${Syncthing.devices.length} device${Syncthing.devices.length === 1 ? "" : "s"}` },
        { icon: "schedule", text: `up ${hero.uptimeLabel()}` }
    ]

    function uptimeLabel() {
        const seconds = Math.max(0, Math.floor(Syncthing.uptime));
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor((seconds % 86400) / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        if (days > 0) return `${days}d ${hours}h`;
        if (hours > 0) return `${hours}h ${minutes}m`;
        return `${minutes}m`;
    }

    onStateChanged: {
        orb.scale = 1.16;
        orbIcon.scale = 0.82;
        pop.restart();
    }

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 16

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 64
            implicitHeight: 64

            CookieShape {
                anchors {
                    fill: parent
                    margins: -7
                }
                points: 7
                color: Appearance.withAlpha(hero.accent, 0.16)
                opacity: hero.syncing ? 0.8 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 220 }
                }

                SequentialAnimation on scale {
                    running: hero.syncing
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.14; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                }
            }

            CookieShape {
                id: orb
                anchors.fill: parent
                points: 7
                color: hero.container

                Behavior on color {
                    ColorAnimation {
                        duration: 320
                        easing.type: Easing.OutCubic
                    }
                }

                NumberAnimation on rotation {
                    running: hero.syncing
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 6000
                }
            }

            MaterialSymbol {
                id: orbIcon
                anchors.centerIn: parent
                text: hero.icon
                iconSize: 28
                color: hero.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            ParallelAnimation {
                id: pop
                SpringAnimation {
                    target: orb
                    property: "scale"
                    to: 1
                    spring: 3.2
                    damping: 0.42
                }
                SpringAnimation {
                    target: orbIcon
                    property: "scale"
                    to: 1
                    spring: 3.8
                    damping: 0.5
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                text: hero.label
                font.pixelSize: 22
                font.weight: 700
                elide: Text.ElideRight
                color: hero.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: Syncthing.version.length > 0
                    ? `${Syncthing.version} · updates every ${Math.round(Syncthing.pollInterval / 1000)} s`
                    : `Updates every ${Math.round(Syncthing.pollInterval / 1000)} s`
                font.pixelSize: 11
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: hero.chips

                    delegate: SyncthingChip {
                        required property var modelData

                        icon: modelData.icon
                        text: modelData.text
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Rectangle {
                id: progressTrack
                Layout.fillWidth: true
                Layout.preferredHeight: 3
                Layout.topMargin: 2
                radius: 1.5
                visible: hero.syncing
                color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.18)
                clip: true

                Rectangle {
                    width: progressTrack.width * 0.3
                    height: parent.height
                    radius: height / 2
                    color: Appearance.m3colors.m3primary
                    x: -width

                    NumberAnimation on x {
                        running: hero.syncing
                        loops: Animation.Infinite
                        from: -progressTrack.width * 0.3
                        to: progressTrack.width
                        duration: 1300
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        M3Button {
            Layout.alignment: Qt.AlignVCenter
            visible: !hero.compact && !hero.rescanning
            label: "Rescan"
            icon: "sync"
            variant: "outlined"
            buttonHeight: 38
            iconSize: 16
            labelSize: 12
            onClicked: hero.rescanRequested()
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: hero.compact && !hero.rescanning
            implicitWidth: 38
            implicitHeight: 38
            iconSize: 18
            variant: "outlined"
            icon: "sync"
            label: "Rescan all folders"
            onClicked: hero.rescanRequested()
        }

        M3LoadingIndicator {
            Layout.alignment: Qt.AlignVCenter
            visible: hero.rescanning
            contained: true
            size: 38
            running: hero.rescanning
            label: "Rescanning all folders"
        }

        M3Button {
            Layout.alignment: Qt.AlignVCenter
            visible: !hero.compact
            label: hero.paused ? "Resume all" : "Pause all"
            icon: hero.paused ? "play_arrow" : "pause"
            variant: "tonal"
            buttonHeight: 38
            iconSize: 16
            labelSize: 12
            onClicked: {
                if (hero.paused) Syncthing.resumeAll();
                else Syncthing.pauseAll();
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: hero.compact
            implicitWidth: 38
            implicitHeight: 38
            iconSize: 18
            variant: "tonal"
            icon: hero.paused ? "play_arrow" : "pause"
            label: hero.paused ? "Resume all" : "Pause all"
            onClicked: {
                if (hero.paused) Syncthing.resumeAll();
                else Syncthing.pauseAll();
            }
        }
    }
}

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Compact expressive status hero with a single primary action: rescan every
// folder and prioritize pending files so connected devices receive them.
Item {
    id: hero

    property bool busy: false

    signal syncRequested()

    readonly property int connectedDevices: Syncthing.devices.filter(d => d.connected && !d.paused).length
    readonly property int pendingFiles: Syncthing.folders.reduce((sum, f) => sum + (f.needFiles ?? 0), 0)
    readonly property color accent: {
        if (Syncthing.state === "error" || Syncthing.state === "disconnected") return Appearance.m3colors.m3error;
        if (Syncthing.state === "syncing" || hero.busy) return Appearance.m3colors.m3primary;
        if (Syncthing.state === "paused") return Appearance.m3colors.m3onSurfaceVariant;
        return Appearance.m3colors.m3tertiary;
    }
    readonly property color container: {
        if (Syncthing.state === "error" || Syncthing.state === "disconnected") return Appearance.m3colors.m3errorContainer;
        if (Syncthing.state === "syncing" || hero.busy) return Appearance.m3colors.m3primaryContainer;
        if (Syncthing.state === "paused") return Appearance.m3colors.m3secondaryContainer;
        return Appearance.m3colors.m3surfaceContainerHighest;
    }
    readonly property string label: {
        if (!Syncthing.ok) return "Not reachable";
        if (Syncthing.paused) return "Paused";
        if (Syncthing.state === "error") return "Sync error";
        if (hero.busy || Syncthing.state === "syncing") return "Syncing";
        return "Up to date";
    }
    readonly property string icon: {
        if (!Syncthing.ok) return "cloud_off";
        if (Syncthing.state === "error") return "error";
        if (Syncthing.paused) return "pause";
        if (hero.busy || Syncthing.state === "syncing") return "sync";
        return "cloud_done";
    }
    readonly property var chips: [
        { icon: "folder", text: `${Syncthing.folders.length} folder${Syncthing.folders.length === 1 ? "" : "s"}` },
        { icon: "devices", text: `${hero.connectedDevices}/${Syncthing.devices.length} online` }
    ].concat(hero.pendingFiles > 0
        ? [{ icon: "swap_vert", text: `${hero.pendingFiles} pending` }]
        : [])

    implicitHeight: heroRow.implicitHeight

    Connections {
        target: Syncthing
        function onStateChanged() {
            orb.scale = 1.16;
            orbIcon.scale = 0.82;
            pop.restart();
        }
    }

    RowLayout {
        id: heroRow
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 14

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 56
            implicitHeight: 56

            CookieShape {
                anchors {
                    fill: parent
                    margins: -6
                }
                points: 7
                color: Appearance.withAlpha(hero.accent, 0.16)
                opacity: hero.busy || Syncthing.state === "syncing" ? 0.8 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 220 }
                }

                SequentialAnimation on scale {
                    running: hero.busy || Syncthing.state === "syncing"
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
                    running: hero.busy || Syncthing.state === "syncing"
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
                iconSize: 26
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
            spacing: 3

            StyledText {
                Layout.fillWidth: true
                text: hero.label
                font.pixelSize: 20
                font.weight: 700
                elide: Text.ElideRight
                color: hero.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: "Rescans all folders and pushes pending files to connected devices"
                font.pixelSize: 11
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.85
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 3
                spacing: 6

                Repeater {
                    model: hero.chips

                    delegate: M3CountChip {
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
                visible: hero.busy || Syncthing.state === "syncing"
                color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.18)
                clip: true

                Rectangle {
                    width: progressTrack.width * 0.3
                    height: parent.height
                    radius: height / 2
                    color: Appearance.m3colors.m3primary
                    x: -width

                    NumberAnimation on x {
                        running: hero.busy || Syncthing.state === "syncing"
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
            visible: !hero.busy && Syncthing.ok
            label: "Rescan & sync"
            icon: "sync"
            variant: "filled"
            buttonHeight: 40
            iconSize: 17
            labelSize: 12
            onClicked: hero.syncRequested()
        }

        M3LoadingIndicator {
            Layout.alignment: Qt.AlignVCenter
            visible: hero.busy
            contained: true
            size: 40
            running: hero.busy
            label: "Rescanning and syncing"
        }
    }
}

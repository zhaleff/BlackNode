import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One known Syncthing device: semantic connection cookie, pulsing dot when
// online and a low-weight pause/resume.
ExpressiveListItem {
    id: row

    required property var device

    interactive: true
    padding: 12

    readonly property bool isPaused: row.device.paused === true
    readonly property bool isConnected: row.device.connected === true && !row.isPaused
    readonly property bool isOffline: !row.isConnected && !row.isPaused
    readonly property string shortId: String(row.device.id ?? "").slice(0, 7)
    readonly property color stateColor: {
        if (row.isPaused) return Appearance.m3colors.m3onSurfaceVariant;
        if (row.isConnected) return Appearance.m3colors.m3primary;
        return Appearance.m3colors.m3error;
    }

    function toggle() {
        if (row.isPaused) Syncthing.resumeDevice(row.device.id);
        else Syncthing.pauseDevice(row.device.id);
    }

    onClicked: row.toggle()

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 36
            implicitHeight: 36

            CookieShape {
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(row.stateColor, row.selected ? 0.28 : 0.16)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: row.isConnected ? "devices" : row.isPaused ? "pause" : "link_off"
                iconSize: 18
                color: row.stateColor
                opacity: row.isOffline ? 0.8 : 1

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            Rectangle {
                id: dot
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 4
                }
                implicitWidth: 9
                implicitHeight: 9
                radius: 4.5
                color: row.stateColor

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }

                SequentialAnimation on opacity {
                    running: row.isConnected
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 0.35
                        duration: 850
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: 850
                        easing.type: Easing.InOutSine
                    }
                    onRunningChanged: if (!running) dot.opacity = 1
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: row.device.name || row.shortId
                font.pixelSize: 13
                font.weight: 600
                elide: Text.ElideRight
                color: row.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurface
            }

            StyledText {
                text: row.isPaused
                    ? "Paused"
                    : row.isConnected ? "Connected" : "Offline"
                font.pixelSize: 11
                font.weight: row.isOffline ? 500 : 400
                color: row.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : row.isOffline ? Appearance.m3colors.m3error : Appearance.m3colors.m3onSurfaceVariant
                opacity: row.isOffline ? 0.75 : row.selected ? 0.8 : 0.85
            }
        }

        SyncthingToggleButton {
            Layout.alignment: Qt.AlignVCenter
            paused: row.isPaused
            tintColor: row.selected
                ? Appearance.m3colors.m3onSecondaryContainer
                : row.stateColor
            label: row.isPaused ? "Resume device" : "Pause device"
            onClicked: row.toggle()
        }
    }
}

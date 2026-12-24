import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One Syncthing device row: clean rounded-rectangle card (18px radius), dense
// typography, online pip and traffic counters. Clicking toggles pause.
ExpressiveListItem {
    id: row

    required property var device

    interactive: true
    padding: 12
    outerRadius: 18
    innerRadius: 14
    hoverRadius: 16

    readonly property bool isPaused: row.device.paused === true
    readonly property bool isConnected: row.device.connected === true && !row.isPaused
    readonly property bool isOffline: !row.isConnected && !row.isPaused
    readonly property string shortId: String(row.device.id ?? "").slice(0, 7)
    readonly property real completion: Number(row.device.completion ?? -1)
    readonly property int sharedFolders: row.device.sharedFolders ?? 0
    readonly property bool showProgress: row.isConnected && row.completion >= 0 && row.completion < 100
    readonly property color stateColor: {
        if (row.isPaused) return Appearance.m3colors.m3onSurfaceVariant;
        if (row.isConnected) return Appearance.m3colors.m3primary;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property color foreground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryForeground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant
    readonly property color accent: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : row.stateColor
    readonly property string stateLabel: row.isPaused
        ? "Paused"
        : row.isConnected ? "Connected" : "Offline"
    readonly property string metaText: {
        const folders = `${row.sharedFolders} shared folder${row.sharedFolders === 1 ? "" : "s"}`;
        const pct = row.completion >= 0 ? `${Math.round(row.completion)}%` : "";
        if (row.isPaused) return folders;
        if (pct.length === 0) return folders;
        return `${folders} · ${pct} synced`;
    }

    function formatBytes(bytes) {
        const value = Number(bytes ?? 0);
        if (value <= 0) return "0 B";
        const units = ["B", "KB", "MB", "GB"];
        let number = value;
        let index = 0;
        while (number >= 1024 && index < units.length - 1) {
            number /= 1024;
            index++;
        }
        return `${number < 10 ? number.toFixed(1) : Math.round(number)} ${units[index]}`;
    }

    function toggle() {
        if (row.isPaused) Syncthing.resumeDevice(row.device.id);
        else Syncthing.pauseDevice(row.device.id);
    }

    onClicked: row.toggle()

    onIsConnectedChanged: pop.restart()

    ParallelAnimation {
        id: pop
        NumberAnimation {
            target: pip
            property: "scale"
            to: 1.12
            duration: 140
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pip
            property: "scale"
            to: 1
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        // Online pip only (cookie shape lives once in the hero).
        Rectangle {
            id: pip
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 10
            implicitHeight: 10
            radius: 5
            color: row.isPaused
                ? Appearance.m3colors.m3onSurfaceVariant
                : row.isConnected
                    ? Appearance.m3colors.m3primary
                    : Appearance.m3colors.m3outline
            border.width: 2
            border.color: row.selected
                ? Appearance.m3colors.m3secondaryContainer
                : Appearance.m3colors.m3surfaceContainerHigh

            Behavior on color { ColorAnimation { duration: 240 } }

            SequentialAnimation on opacity {
                running: row.isConnected
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.4
                    duration: 850
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 1
                    duration: 850
                    easing.type: Easing.InOutSine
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
                font.pixelSize: 14
                font.weight: 700
                elide: Text.ElideRight
                color: row.foreground
                Behavior on color { ColorAnimation { duration: 180 } }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledText {
                    text: row.stateLabel
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.accent
                    Behavior on color { ColorAnimation { duration: 180 } }
                }

                StyledText {
                    text: `· ${row.metaText}`
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    color: row.secondaryForeground
                    opacity: 0.8
                }

                Item { Layout.fillWidth: true }

                Row {
                    spacing: 3
                    visible: row.isConnected

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "arrow_downward"
                        iconSize: 12
                        color: row.secondaryForeground
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.formatBytes(row.device.inBytesTotal)
                        font.pixelSize: 10
                        font.weight: 600
                        color: row.secondaryForeground
                        opacity: 0.8
                    }
                }

                Row {
                    spacing: 3
                    visible: row.isConnected

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "arrow_upward"
                        iconSize: 12
                        color: row.secondaryForeground
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.formatBytes(row.device.outBytesTotal)
                        font.pixelSize: 10
                        font.weight: 600
                        color: row.secondaryForeground
                        opacity: 0.8
                    }
                }

                StyledText {
                    visible: row.shortId.length > 0
                    text: `· ${row.shortId}`
                    font.pixelSize: 9
                    font.weight: 600
                    color: row.secondaryForeground
                    opacity: 0.55
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2
                visible: row.showProgress
                implicitHeight: 4
                radius: 2
                color: Appearance.withAlpha(
                    row.selected ? row.foreground : Appearance.m3colors.m3primary, 0.18)
                clip: true

                Rectangle {
                    width: Math.max(4, parent.width * row.completion / 100)
                    height: parent.height
                    radius: height / 2
                    color: row.selected ? row.foreground : Appearance.m3colors.m3primary
                    Behavior on width {
                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                    }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            SyncthingToggleButton {
                size: 36
                paused: row.isPaused
                tintColor: row.accent
                label: row.isPaused ? "Resume device" : "Pause device"
                onClicked: row.toggle()
            }
        }
    }
}

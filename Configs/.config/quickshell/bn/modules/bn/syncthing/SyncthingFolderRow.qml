import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One Syncthing folder row: clean rounded-rectangle card (18px radius),
// dense typography (bold title, muted tabular metadata) and trailing open /
// pause actions. Clicking the row toggles pause, same as the keyboard action.
ExpressiveListItem {
    id: row

    required property var folder

    signal openRequested()

    interactive: true
    padding: 12
    outerRadius: 18
    innerRadius: 14
    hoverRadius: 16

    readonly property string folderState: row.folder.state ?? "idle"
    readonly property bool isPaused: row.folder.paused === true
    readonly property int pending: row.folder.needFiles ?? 0
    readonly property real completion: Math.max(0, Math.min(100, Number(row.folder.completion ?? 100)))
    readonly property bool showProgress: !row.isPaused
        && (row.folderState === "syncing" || row.completion < 100)
    readonly property bool indeterminate: row.folderState === "syncing" && row.completion >= 100
    readonly property color stateColor: {
        if (row.folderState === "error") return Appearance.m3colors.m3error;
        if (row.folderState === "paused") return Appearance.m3colors.m3onSurfaceVariant;
        if (row.folderState === "syncing") return Appearance.m3colors.m3primary;
        return Appearance.m3colors.m3tertiary;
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
    readonly property string stateLabel: {
        if (row.folderState === "error") return "Error";
        if (row.folderState === "paused") return "Paused";
        if (row.folderState === "syncing") return "Syncing";
        return "Synced";
    }
    readonly property string stateIcon: {
        if (row.folderState === "error") return "error";
        if (row.folderState === "paused") return "pause";
        if (row.folderState === "syncing") return "sync";
        return "check";
    }
    readonly property string metaText: `${row.folder.localFiles ?? 0}/${row.folder.globalFiles ?? 0} files · ${Math.round(row.completion)}%`
    readonly property string lastFile: String(row.folder.lastFile ?? "")
    readonly property string lastTime: String(row.folder.lastFileTime ?? "")

    function toggle() {
        if (row.isPaused) Syncthing.resumeFolder(row.folder.id);
        else Syncthing.pauseFolder(row.folder.id);
    }

    onClicked: row.toggle()

    onFolderStateChanged: pop.restart()

    ParallelAnimation {
        id: pop
        NumberAnimation {
            target: stateDot
            property: "scale"
            to: 1.12
            duration: 140
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: stateDot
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

        // Small status dot only (cookie shape lives once in the hero).
        Rectangle {
            id: stateDot
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 10
            implicitHeight: 10
            radius: 5
            color: row.stateColor

            Behavior on color { ColorAnimation { duration: 180 } }

            NumberAnimation on rotation {
                running: row.folderState === "syncing"
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1600
                easing.type: Easing.Linear
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: row.folder.label || row.folder.id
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

                Rectangle {
                    visible: row.pending > 0
                    implicitWidth: pendingRow.implicitWidth + 12
                    implicitHeight: 20
                    radius: 10
                    color: Appearance.withAlpha(row.accent, 0.14)

                    Row {
                        id: pendingRow
                        anchors.centerIn: parent
                        spacing: 4

                        MaterialSymbol {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "swap_vert"
                            iconSize: 12
                            color: row.accent
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${row.pending} pending`
                            font.pixelSize: 10
                            font.weight: 700
                            color: row.accent
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: row.lastFile.length > 0

                StyledText {
                    Layout.fillWidth: true
                    text: `${row.lastFile}${row.lastTime.length > 0 ? ` · ${row.lastTime}` : ""}`
                    font.pixelSize: 10
                    font.family: "monospace"
                    elide: Text.ElideRight
                    color: row.secondaryForeground
                    opacity: 0.75
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2
                visible: row.showProgress
                implicitHeight: 4
                radius: 2
                color: Appearance.withAlpha(
                    row.selected ? row.foreground : row.stateColor, 0.18)
                clip: true

                Rectangle {
                    visible: !row.indeterminate
                    width: parent.width * row.completion / 100
                    height: parent.height
                    radius: height / 2
                    color: row.selected ? row.foreground : row.stateColor
                    Behavior on width {
                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                    }
                }

                Rectangle {
                    id: runner
                    visible: row.indeterminate
                    width: parent.width * 0.34
                    height: parent.height
                    radius: height / 2
                    color: row.selected ? row.foreground : row.stateColor
                    x: -width

                    NumberAnimation on x {
                        running: row.showProgress && row.indeterminate
                        loops: Animation.Infinite
                        from: -runner.width
                        to: row.width
                        duration: 1400
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            M3IconButton {
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                icon: "folder_open"
                label: "Open folder"
                variant: "standard"
                foregroundColor: row.secondaryForeground
                onClicked: row.openRequested()
            }

            SyncthingToggleButton {
                size: 36
                paused: row.isPaused
                tintColor: row.accent
                label: row.isPaused ? "Resume folder" : "Pause folder"
                onClicked: row.toggle()
            }
        }
    }
}

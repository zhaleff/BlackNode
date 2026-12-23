import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One Syncthing folder as an expressive row: state cookie, pending badge and
// a low-weight pause/resume. Clicking the row toggles it too.
ExpressiveListItem {
    id: row

    required property var folder

    property bool busy: false

    signal openRequested()

    interactive: true
    padding: 12

    readonly property string folderState: row.folder.state ?? "idle"
    readonly property bool isPaused: row.folder.paused === true
    readonly property int pending: row.folder.needFiles ?? 0
    readonly property color stateColor: {
        if (row.folderState === "error") return Appearance.m3colors.m3error;
        if (row.folderState === "paused") return Appearance.m3colors.m3onSurfaceVariant;
        if (row.folderState === "syncing") return Appearance.m3colors.m3primary;
        return Appearance.m3colors.m3tertiary;
    }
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

    function toggle() {
        if (row.isPaused) Syncthing.resumeFolder(row.folder.id);
        else Syncthing.pauseFolder(row.folder.id);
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
                points: 5
                color: Appearance.withAlpha(row.stateColor, row.selected ? 0.28 : 0.18)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                id: stateGlyph
                anchors.centerIn: parent
                text: row.stateIcon
                iconSize: 18
                color: row.stateColor

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }

                SequentialAnimation on scale {
                    running: row.pending > 0 || row.folderState === "syncing"
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                    onRunningChanged: if (!running) stateGlyph.scale = 1
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: row.folder.label || row.folder.id
                font.pixelSize: 13
                font.weight: 600
                elide: Text.ElideRight
                color: row.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurface
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                StyledText {
                    text: row.stateLabel
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : row.stateColor
                }

                StyledText {
                    text: `· ${row.folder.localFiles ?? 0}/${row.folder.globalFiles ?? 0}`
                    font.pixelSize: 11
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    visible: String(row.folder.lastFile ?? "").length > 0
                    Layout.fillWidth: true
                    text: `· ${row.folder.lastFile ?? ""} · ${row.folder.lastFileTime ?? ""}`
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.75
                }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 34
            implicitHeight: 34
            iconSize: 18
            icon: "folder_open"
            label: "Open folder in file manager"
            foregroundColor: row.selected
                ? Appearance.m3colors.m3onSecondaryContainer
                : "transparent"
            opacity: hovered || row.selected ? 1 : 0.5
            onClicked: row.openRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }

        SyncthingToggleButton {
            Layout.alignment: Qt.AlignVCenter
            visible: !row.busy
            paused: row.isPaused
            tintColor: row.selected
                ? Appearance.m3colors.m3onSecondaryContainer
                : row.stateColor
            label: row.isPaused ? "Resume folder" : "Pause folder"
            onClicked: row.toggle()
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            visible: row.busy
            implicitWidth: 34
            implicitHeight: 34

            M3LoadingIndicator {
                anchors.centerIn: parent
                contained: true
                size: 30
                running: row.busy
                label: "Rescanning folder"
            }
        }
    }
}

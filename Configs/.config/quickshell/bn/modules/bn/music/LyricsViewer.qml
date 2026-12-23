import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Lyrics body: an adaptive five-line window for synced lyrics (the active
// line stays centered while each slot grows with its content), a scrollable
// list for unsynced lyrics, soft edge fades and a clean empty state.
Item {
    id: root

    component LyricSlot: Item {
        id: slot
        property int offset: 0

        readonly property int lineIndex: Music.lyricIndex + slot.offset
        readonly property bool valid: slot.lineIndex >= 0 && slot.lineIndex < Music.lyrics.length
        readonly property bool active: slot.offset === 0

        implicitHeight: lineText.implicitHeight
        height: slot.valid ? implicitHeight : 0

        StyledText {
            id: lineText
            anchors {
                left: parent.left
                right: parent.right
                leftMargin: 10
                rightMargin: 10
            }
            visible: slot.valid
            text: slot.valid ? Music.lyrics[slot.lineIndex].text : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: slot.active ? 6 : 4
            elide: Text.ElideRight
            font.pixelSize: slot.active ? 26 : 15
            font.weight: slot.active ? 800 : 400
            color: slot.active
                ? Appearance.m3colors.m3primary
                : Appearance.m3colors.m3onSurfaceVariant
            opacity: slot.active
                ? 1
                : Math.abs(slot.offset) === 1
                    ? 0.45
                    : Math.abs(slot.offset) === 2 ? 0.15 : 0.07
        }

        MouseArea {
            anchors.fill: parent
            enabled: slot.valid && Music.lyrics[slot.lineIndex].time >= 0
            cursorShape: slot.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: Music.seekToTime(Music.lyrics[slot.lineIndex].time)
        }
    }

    Item {
        anchors.fill: parent
        clip: true
        visible: Music.lyricsSynced

        LyricSlot {
            id: activeSlot
            offset: 0
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
        }

        LyricSlot {
            id: previousOne
            offset: -1
            anchors {
                left: parent.left
                right: parent.right
                bottom: activeSlot.top
                bottomMargin: 4
            }
        }

        LyricSlot {
            id: previousTwo
            offset: -2
            anchors {
                left: parent.left
                right: parent.right
                bottom: previousOne.top
                bottomMargin: 2
            }
        }

        LyricSlot {
            id: previousThree
            offset: -3
            anchors {
                left: parent.left
                right: parent.right
                bottom: previousTwo.top
                bottomMargin: 2
            }
        }


        LyricSlot {
            id: nextOne
            offset: 1
            anchors {
                left: parent.left
                right: parent.right
                top: activeSlot.bottom
                topMargin: 4
            }
        }

        LyricSlot {
            id: nextTwo
            offset: 2
            anchors {
                left: parent.left
                right: parent.right
                top: nextOne.bottom
                topMargin: 2
            }
        }

        LyricSlot {
            id: nextThree
            offset: 3
            anchors {
                left: parent.left
                right: parent.right
                top: nextTwo.bottom
                topMargin: 2
            }
        }

    }

    ListView {
        anchors.fill: parent
        visible: !Music.lyricsSynced
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: Music.lyricsSynced ? [] : Music.lyrics

        delegate: StyledText {
            required property var modelData
            x: 10
            width: ListView.view.width - 20
            text: modelData.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.pixelSize: 15
            color: Appearance.m3colors.m3onSurfaceVariant
            opacity: 0.55
        }
    }

    Rectangle {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: 24
        gradient: Gradient {
            GradientStop { position: 0.0; color: Appearance.m3colors.m3surface }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
        }
        height: 24
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        visible: Music.lyrics.length === 0
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignHCenter
            text: "lyrics"
            iconSize: 35
            color: Appearance.m3colors.m3onSurfaceVariant
            opacity: 0.6
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Music.lyricsState === "loading" ? "Looking for lyrics..." : "No lyrics found"
            font.pixelSize: 15
            color: Appearance.m3colors.m3onSurfaceVariant
            opacity: 0.7
        }
    }
}

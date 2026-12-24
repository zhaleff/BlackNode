import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Scrollable lyrics with progressive reveal and auto-follow while synced.
Item {
    id: root

    property bool followCurrent: true

    readonly property bool waitingForLyric: Music.lyricsSynced
        && Music.lyrics.length > 0
        && Music.lyricIndex < 0

    Component.onCompleted: {
        if (Music.lyricIndex >= 0) list.follow();
        else list.followY = list.contentY;
    }

    ListView {
        id: list
        PanelWheelHandler {
            flickable: list
            onManualScroll: {
                root.followCurrent = false;
                followAnim.stop();
                animating = false;
            }
        }
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        height: Math.min(parent.height, 238)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: Music.lyrics
        cacheBuffer: 600
        enabled: !root.waitingForLyric
        opacity: root.waitingForLyric ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: 220 }
        }

        property bool animating: false
        property real followY: 0

        function targetY() {
            if (Music.lyricIndex < 0) return 0;
            const item = itemAtIndex(Music.lyricIndex);
            const limit = Math.max(0, contentHeight - height);
            if (!item) return Math.max(0, Math.min(limit, Music.lyricIndex * 58 - height / 2));
            return Math.max(0, Math.min(limit, item.y + item.height / 2 - height / 2));
        }

        function follow() {
            if (!Music.lyricsSynced || Music.lyricIndex < 0) return;
            const item = itemAtIndex(Music.lyricIndex);
            if (!item) {
                positionViewAtIndex(Music.lyricIndex, ListView.Center);
                followY = contentY;
                return;
            }
            animating = true;
            followY = targetY();
            followAnim.to = followY;
            followAnim.restart();
        }

        // Only explicit manual scrolling (wheel, drag or flick) stops auto-follow.
        // Hover or ListView layout adjustments must never break the animation.
        onMovementStarted: {
            root.followCurrent = false;
            followAnim.stop();
            animating = false;
        }

        onFlickStarted: {
            root.followCurrent = false;
            followAnim.stop();
            animating = false;
        }

        NumberAnimation {
            id: followAnim
            target: list
            property: "contentY"
            duration: 260
            easing.type: Easing.OutCubic
            onFinished: {
                list.animating = false;
                list.followY = list.contentY;
            }
        }

    delegate: Item {
        id: row
        required property int index
        required property var modelData

        readonly property bool active: index === Music.lyricIndex
        readonly property int distance: Music.lyricIndex < 0
            ? 99
            : Math.abs(index - Music.lyricIndex)

        width: ListView.view.width
        height: 58
        opacity: 0
        transform: Translate { id: rowShift; y: 6 }

        Component.onCompleted: rowIntro.start()

        ParallelAnimation {
            id: rowIntro
            NumberAnimation { target: row; property: "opacity"; to: 1; duration: 220 }
            NumberAnimation {
                target: rowShift
                property: "y"
                to: 0
                duration: 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: row.modelData.time >= 0
            cursorShape: row.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                Music.seekToTime(row.modelData.time);
                root.followCurrent = true;
            }
        }

        StyledText {
            anchors {
                left: parent.left
                right: parent.right
                leftMargin: 10
                rightMargin: 10
                verticalCenter: parent.verticalCenter
            }
            text: row.modelData.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: row.active ? 2 : 1
            elide: Text.ElideRight
            font.pixelSize: row.active ? 24 : 14
            font.weight: row.active ? 900 : 400
            font.letterSpacing: row.active ? -0.3 : 0
            color: row.active
                ? Appearance.m3colors.m3primary
                : Appearance.m3colors.m3onSurfaceVariant
            opacity: row.active
                ? 1
                : row.distance === 1 ? 0.45 : 0.18

            Behavior on opacity {
                NumberAnimation { duration: 240 }
            }
        }
    }
    }

    // No active line (intro, instrumental gap or seek before the first line):
    // wait with an animated note instead of highlighting the next lyric.
    Item {
        id: waiting
        anchors.centerIn: parent
        width: 120
        height: 92
        visible: opacity > 0
        opacity: root.waitingForLyric ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 220 }
        }

        Item {
            id: noteWrap
            anchors.horizontalCenter: parent.horizontalCenter
            y: 2
            width: 54
            height: 54

            CookieShape {
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(Appearance.m3colors.m3primary, 0.16)

                NumberAnimation on rotation {
                    running: root.waitingForLyric
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 9000
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: 24
                color: Appearance.m3colors.m3primary

                SequentialAnimation on scale {
                    running: root.waitingForLyric
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.15; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.95; duration: 700; easing.type: Easing.InOutSine }
                }
            }
        }

        Row {
            anchors {
                top: noteWrap.bottom
                topMargin: 8
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 7

            Repeater {
                model: 3

                delegate: Rectangle {
                    required property int index

                    width: 6
                    height: 6
                    radius: 3
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.25

                    SequentialAnimation on opacity {
                        running: root.waitingForLyric
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 170 }
                        NumberAnimation { to: 1; duration: 260 }
                        NumberAnimation { to: 0.25; duration: 260 }
                        PauseAnimation { duration: (2 - index) * 170 }
                    }
                }
            }
        }
    }

    Connections {
        target: Music

        function onLyricIndexChanged() {
            if (root.followCurrent) list.follow();
        }

        function onLyricsChanged() {
            root.followCurrent = true;
            list.followY = list.contentY;
            list.follow();
        }
    }

    Rectangle {
        anchors {
            top: list.top
            left: parent.left
            right: parent.right
        }
        height: 30
        gradient: Gradient {
            GradientStop { position: 0.0; color: Appearance.m3colors.m3surface }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        anchors {
            bottom: list.bottom
            left: parent.left
            right: parent.right
        }
        height: 30
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
        }
    }

    Rectangle {
        id: backPill
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: list.bottom
            bottomMargin: 6
        }
        width: backRow.implicitWidth + 24
        height: 32
        radius: 16
        color: Appearance.m3colors.m3secondaryContainer
        visible: Music.lyricsSynced && !root.followCurrent && !root.waitingForLyric

        Row {
            id: backRow
            anchors.centerIn: parent
            spacing: 6

            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                text: "my_location"
                iconSize: 15
                color: Appearance.m3colors.m3onSecondaryContainer
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Back to current"
                font.pixelSize: 11
                font.weight: 600
                color: Appearance.m3colors.m3onSecondaryContainer
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.followCurrent = true;
                list.follow();
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        visible: Music.lyrics.length === 0
        spacing: 8

        M3CookieBadge {
            Layout.alignment: Qt.AlignHCenter
            size: 52
            points: 6
            icon: "lyrics"
            containerColor: Appearance.withAlpha(Appearance.m3colors.m3primaryContainer, 0.7)
            iconColor: Appearance.m3colors.m3onPrimaryContainer
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Music.lyricsState === "loading"
                ? "Looking for lyrics…"
                : "No synced lyrics"
            font.pixelSize: 14
            font.weight: 600
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            visible: Music.lyricsState !== "loading"
                && (Music.album.length > 0 || Music.artist.length > 0)
            text: Music.album.length > 0
                ? Music.album
                : Music.artist
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 12
            color: Appearance.m3colors.m3onSurfaceVariant
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            visible: Music.lyricsState !== "loading" && Music.length > 0
            text: `Audio output · ${Math.round(Music.volume * 100)}% · ${Music.identity.length > 0 ? Music.identity : "Music"}`
            font.pixelSize: 10
            color: Appearance.m3colors.m3onSurfaceVariant
            opacity: 0.7
        }
    }
}

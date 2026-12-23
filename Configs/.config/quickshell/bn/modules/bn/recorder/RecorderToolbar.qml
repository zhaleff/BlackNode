import qs.modules.common
import qs.modules.bn.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Floating recorder bar. Before recording it shows cookie toggles for mode
// and audio plus an expressive Record button; while recording it contracts to
// a live badge, waveform, timer and a cookie Stop.
PanelWindow {
    id: root

    signal dismiss()

    readonly property bool recording: RecorderService.isRecording

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:recorder"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 132

    mask: Region {
        item: pill
    }

    PanelNavigation {
        id: navigation
        keyActions: ({
            [Qt.Key_Space]: () => RecorderService.isRecording
                ? RecorderService.stopRecording()
                : RecorderService.startRecording(),
            [Qt.Key_A]: () => RecorderService.mode = "area",
            [Qt.Key_S]: () => RecorderService.mode = "screen",
            [Qt.Key_M]: () => RecorderService.recordMic = !RecorderService.recordMic,
            [Qt.Key_V]: () => RecorderService.recordAudio = !RecorderService.recordAudio
        })
        onCloseRequested: {
            if (!RecorderService.isRecording) root.dismiss();
        }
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
        // Area selection is not reliable in this session, so only offer screen.
        RecorderService.mode = "screen";
        keyCatcher.forceActiveFocus();
        intro.start();
    }

    ParallelAnimation {
        id: intro
        NumberAnimation {
            target: pill
            property: "opacity"
            to: 1
            duration: 240
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pill
            property: "scale"
            to: 1
            duration: 340
            easing.type: Easing.OutBack
        }
    }

    NumberAnimation {
        id: timerPop
        target: timerText
        property: "scale"
        to: 1
        duration: 220
        easing.type: Easing.OutCubic
    }

    Rectangle {
        id: pill
        y: 68
        x: root.recording ? parent.width - width - 24 : (parent.width - width) / 2
        width: root.recording
            ? miniRow.implicitWidth + 24
            : fullRow.implicitWidth + 24
        height: root.recording ? 52 : 60
        radius: height / 2
        color: Appearance.withAlpha(Appearance.m3colors.m3surfaceContainerHigh,
            root.recording ? 0.97 : 0.95)
        border.width: root.recording ? 0 : 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.55)
        opacity: 0
        scale: 0.96

        Behavior on x {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }
        Behavior on border.color {
            ColorAnimation { duration: 240 }
        }

        RowLayout {
            id: fullRow
            anchors.centerIn: parent
            spacing: 8
            opacity: root.recording ? 0 : 1
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            RecorderCookieButton {
                Layout.alignment: Qt.AlignVCenter
                icon: "monitor"
                label: "Record the screen"
                points: 6
                active: true
                onClicked: RecorderService.mode = "screen"
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: 22
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.6)
            }

            RecorderCookieButton {
                Layout.alignment: Qt.AlignVCenter
                icon: "volume_up"
                label: RecorderService.recordAudio ? "Disable system audio" : "Record system audio"
                points: 5
                active: RecorderService.recordAudio
                activeContainer: Appearance.m3colors.m3secondary
                activeForeground: Appearance.m3colors.m3onSecondary
                onClicked: RecorderService.recordAudio = !RecorderService.recordAudio
            }

            RecorderCookieButton {
                Layout.alignment: Qt.AlignVCenter
                icon: "mic"
                label: RecorderService.recordMic ? "Disable microphone" : "Record microphone"
                points: 5
                active: RecorderService.recordMic
                activeContainer: Appearance.m3colors.m3secondary
                activeForeground: Appearance.m3colors.m3onSecondary
                onClicked: RecorderService.recordMic = !RecorderService.recordMic
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: 22
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.6)
            }

            RecorderCookieButton {
                Layout.alignment: Qt.AlignVCenter
                icon: RecorderService.fps >= 60 ? "60fps_select" : "30fps_select"
                label: RecorderService.fps >= 60 ? "60 FPS" : "30 FPS"
                points: 4
                active: RecorderService.fps >= 60
                activeContainer: Appearance.m3colors.m3tertiaryContainer
                activeForeground: Appearance.m3colors.m3onTertiaryContainer
                onClicked: RecorderService.fps = RecorderService.fps >= 60 ? 30 : 60
            }

            RecorderCookieButton {
                Layout.alignment: Qt.AlignVCenter
                icon: RecorderService.showCursor ? "mouse" : "mouse"
                label: RecorderService.showCursor ? "Hide cursor" : "Show cursor"
                points: 4
                active: RecorderService.showCursor
                activeContainer: Appearance.m3colors.m3tertiaryContainer
                activeForeground: Appearance.m3colors.m3onTertiaryContainer
                onClicked: RecorderService.showCursor = !RecorderService.showCursor
            }

            Rectangle {
                id: recordButton
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: recordRow.implicitWidth + 28
                implicitHeight: 40
                radius: 20
                color: Appearance.m3colors.m3error
                opacity: RecorderService.selecting ? 0.5 : 1
                scale: recordPointer.pressed ? 0.95 : recordHover.hovered ? 1.04 : 1

                Behavior on scale {
                    SpringAnimation { spring: 4.2; damping: 0.55 }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                Row {
                    id: recordRow
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        id: recordDot
                        anchors.verticalCenter: parent.verticalCenter
                        text: "radio_button_checked"
                        iconSize: 18
                        color: Appearance.m3colors.m3onError

                        SequentialAnimation on opacity {
                            running: recordHover.hovered
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.4; duration: 600 }
                            NumberAnimation { to: 1; duration: 600 }
                            onRunningChanged: if (!running) recordDot.opacity = 1
                        }
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Record"
                        font.pixelSize: 12
                        font.weight: 600
                        color: Appearance.m3colors.m3onError
                    }
                }

                HoverHandler {
                    id: recordHover
                    enabled: !RecorderService.selecting
                }

                MouseArea {
                    id: recordPointer
                    anchors.fill: parent
                    enabled: !RecorderService.selecting
                    cursorShape: Qt.PointingHandCursor
                    onClicked: RecorderService.startRecording()
                }

                Accessible.role: Accessible.Button
                Accessible.name: "Start recording"
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 18
                icon: "close"
                label: "Close recorder"
                onClicked: root.dismiss()
            }
        }

        RowLayout {
            id: miniRow
            anchors.centerIn: parent
            spacing: 10
            opacity: root.recording ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            Item {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 20
                implicitHeight: 20

                CookieShape {
                    anchors.fill: parent
                    points: 4
                    color: Appearance.m3colors.m3error
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 7
                    height: 7
                    radius: 3.5
                    color: Appearance.m3colors.m3onError

                    SequentialAnimation on opacity {
                        running: root.recording
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 600 }
                        NumberAnimation { to: 1; duration: 600 }
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: "REC"
                font.pixelSize: 10
                font.weight: 700
                font.family: Appearance.font.family.numbers
                color: Appearance.m3colors.m3error
            }

            RecorderWaveform {
                Layout.alignment: Qt.AlignVCenter
                running: root.recording
            }

            StyledText {
                id: timerText
                Layout.alignment: Qt.AlignVCenter
                text: RecorderService.elapsedLabel
                font.pixelSize: 14
                font.weight: 600
                font.family: Appearance.font.family.numbers
                color: Appearance.m3colors.m3onSurface

                onTextChanged: {
                    timerText.scale = 1.08;
                    timerPop.restart();
                }
            }

            M3Button {
                Layout.alignment: Qt.AlignVCenter
                label: "Stop"
                icon: "stop"
                variant: "filled"
                destructive: true
                buttonHeight: 34
                iconSize: 16
                labelSize: 12
                onClicked: RecorderService.stopRecording()
            }
        }
    }
}

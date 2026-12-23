import qs.modules.common
import qs.modules.bn.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Floating recorder pill. Pre-recording it shows mode, audio toggles and
// Record; while recording it contracts to a timer + Stop.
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
    implicitHeight: 112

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

    Component.onCompleted: keyCatcher.forceActiveFocus()

    Rectangle {
        id: pill
        y: 48
        x: root.recording ? parent.width - width - 24 : (parent.width - width) / 2
        width: root.recording
            ? miniRow.implicitWidth + 28
            : fullRow.implicitWidth + 28
        height: root.recording ? 48 : 56
        radius: height / 2
        color: Appearance.m3colors.m3surface
        border.width: 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.4)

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

        RowLayout {
            id: fullRow
            anchors.centerIn: parent
            spacing: 8
            opacity: root.recording ? 0 : 1
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 18
                icon: "crop_free"
                variant: RecorderService.mode === "area" ? "tonal" : "surface"
                label: "Record an area"
                onClicked: RecorderService.mode = "area"
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 18
                icon: "monitor"
                variant: RecorderService.mode === "screen" ? "tonal" : "surface"
                label: "Record the screen"
                onClicked: RecorderService.mode = "screen"
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: 24
                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.6)
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 18
                icon: "volume_up"
                variant: RecorderService.recordAudio ? "tonal" : "surface"
                label: RecorderService.recordAudio ? "Disable system audio" : "Record system audio"
                onClicked: RecorderService.recordAudio = !RecorderService.recordAudio
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 18
                icon: "mic"
                variant: RecorderService.recordMic ? "tonal" : "surface"
                label: RecorderService.recordMic ? "Disable microphone" : "Record microphone"
                onClicked: RecorderService.recordMic = !RecorderService.recordMic
            }

            M3Button {
                Layout.alignment: Qt.AlignVCenter
                label: "Record"
                icon: "radio_button_checked"
                variant: "filled"
                destructive: true
                buttonHeight: 40
                iconSize: 18
                labelSize: 12
                enabled: !RecorderService.selecting
                onClicked: RecorderService.startRecording()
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
            spacing: 8
            opacity: root.recording ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 10
                height: 10
                radius: 5
                color: Appearance.m3colors.m3error

                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: root.recording
                    NumberAnimation { to: 0.25; duration: 600 }
                    NumberAnimation { to: 1; duration: 600 }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: RecorderService.elapsedLabel
                font.pixelSize: 14
                font.weight: 600
                font.family: Appearance.font.family.numbers
                color: Appearance.m3colors.m3onSurface
            }

            M3Button {
                Layout.alignment: Qt.AlignVCenter
                label: "Stop"
                icon: "stop"
                variant: "tonal"
                destructive: true
                buttonHeight: 36
                iconSize: 16
                labelSize: 12
                onClicked: RecorderService.stopRecording()
            }
        }
    }
}

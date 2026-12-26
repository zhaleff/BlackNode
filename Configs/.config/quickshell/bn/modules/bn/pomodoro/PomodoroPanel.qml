import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false

    // Expressive animation hierarchy (purpose -> duration, interruptible):
    //  1. Panel container: spring 0.96 -> 1, 300ms / 180ms (PanelSurface).
    //  2. Phase transitions: ring color 300ms snappy, badge color 300ms +
    //     spring pulse, control morph 240ms microBounce — semantic changes.
    //  3. Micro feedback: timer tick 180ms fade, cycle dots spring, ending
    //     pulse 520ms, shared M3 hover/press 100-160ms.

    readonly property color phaseColor: Pomodoro.endingSoon
        ? Appearance.m3colors.m3error
        : Pomodoro.phase === "focus"
            ? Appearance.m3colors.m3primary
            : Pomodoro.phase === "short"
                ? Appearance.m3colors.m3tertiary
                : Appearance.m3colors.m3secondary
    readonly property string phaseIcon: Pomodoro.phase === "focus"
        ? "local_fire_department"
        : Pomodoro.phase === "short" ? "coffee" : "self_improvement"

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:pomodoro"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    PanelNavigation {
        id: navigation
        keyActions: ({
            [Qt.Key_Space]: () => Pomodoro.toggle(),
            [Qt.Key_R]: () => Pomodoro.reset(),
            [Qt.Key_S]: () => Pomodoro.skip()
        })
        onCloseRequested: root.requestClose()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (navigation.handleKey(event)) event.accepted = true;
        }
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            keyCatcher.forceActiveFocus();
        }
    }

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: Math.min(parent.width - 64, 460)
        surfaceHeight: Math.min(parent.height - 100, contentColumn.implicitHeight + 40)
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 16

            PanelHeader {
                title: "Pomodoro"
                subtitle: `${Pomodoro.phaseLabel} · ${Math.round(Pomodoro.durationSeconds / 60)} min`
                icon: "timer"
                iconPoints: 7 // M3E Cookie7Sided

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close pomodoro"
                    onClicked: root.requestClose()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 250

                ProgressRing {
                    anchors.centerIn: parent
                    width: 230
                    height: 230
                    progress: Pomodoro.progress
                    color: root.phaseColor
                    thickness: 6

                    Behavior on color {
                        ColorAnimation {
                            duration: 300
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    M3CookieBadge {
                        id: phaseBadge
                        Layout.alignment: Qt.AlignHCenter
                        size: 44
                        points: 7
                        icon: root.phaseIcon
                        containerColor: Appearance.withAlpha(root.phaseColor, 0.18)
                        iconColor: root.phaseColor
                        property real phasePulse: 1
                        scale: phaseBadge.phasePulse

                        Behavior on containerColor { ColorAnimation { duration: 300 } }
                        Behavior on iconColor { ColorAnimation { duration: 300 } }
                        Behavior on phasePulse {
                            SpringAnimation { spring: 3.4; damping: 0.5 }
                        }

                        Timer {
                            id: phasePulseTimer
                            interval: 60
                            onTriggered: phaseBadge.phasePulse = 1
                        }

                        Connections {
                            target: Pomodoro
                            function onPhaseChanged() {
                                phaseBadge.phasePulse = 0.9;
                                phasePulseTimer.start();
                            }
                        }
                    }

                    Connections {
                        target: Pomodoro
                        function onRemainingSecondsChanged() {
                            if (Pomodoro.running) tickFade.restart();
                        }
                    }

                    SequentialAnimation {
                        id: tickFade
                        NumberAnimation {
                            target: timerText
                            property: "opacity"
                            to: 0.72
                            duration: 60
                        }
                        NumberAnimation {
                            target: timerText
                            property: "opacity"
                            to: 1
                            duration: 160
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }

                    StyledText {
                        id: timerText
                        Layout.alignment: Qt.AlignHCenter
                        text: Pomodoro.timeLabel
                        font.family: Appearance.font.family.numbers
                        font.pixelSize: 48
                        font.weight: 700
                        color: Pomodoro.endingSoon
                            ? Appearance.m3colors.m3error
                            : Appearance.m3colors.m3onSurface

                        Behavior on color {
                            ColorAnimation { duration: 220 }
                        }

                        SequentialAnimation on scale {
                            running: Pomodoro.endingSoon
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.08; duration: 260; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 260; easing.type: Easing.InOutSine }
                            onRunningChanged: if (!running) timerText.scale = 1
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Pomodoro.phaseLabel
                        font.pixelSize: 11
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 2
                        spacing: 6

                        Repeater {
                            model: Pomodoro.cyclesBeforeLong

                            delegate: Rectangle {
                                required property int index
                                readonly property bool filled: index < Pomodoro.cycleProgress

                                width: filled ? 14 : 6
                                height: 6
                                radius: 3
                                color: filled
                                    ? root.phaseColor
                                    : Appearance.m3colors.m3surfaceContainerHighest

                                Behavior on width {
                                    SpringAnimation {
                                        spring: 3.5
                                        damping: 0.45
                                    }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: 180 }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 44
                    implicitHeight: 44
                    iconSize: 22
                    icon: "restart_alt"
                    variant: "surface"
                    label: "Reset timer"
                    onClicked: Pomodoro.reset()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Pomodoro.running ? 84 : 76
                    implicitHeight: 56
                    iconSize: 30
                    icon: Pomodoro.running ? "pause" : "play_arrow"
                    variant: "filled"
                    radius: Pomodoro.running ? 28 : 18
                    label: Pomodoro.running ? "Pause" : "Start"
                    onClicked: Pomodoro.toggle()

                    Behavior on radius {
                        NumberAnimation {
                            duration: 240
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.microBounce
                        }
                    }
                    Behavior on implicitWidth {
                        NumberAnimation {
                            duration: 240
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.microBounce
                        }
                    }
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 44
                    implicitHeight: 44
                    iconSize: 22
                    icon: "skip_next"
                    variant: "surface"
                    label: "Skip phase"
                    onClicked: Pomodoro.skip()
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: "Space play/pause · R reset · S skip"
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.6
            }
        }
    }
}

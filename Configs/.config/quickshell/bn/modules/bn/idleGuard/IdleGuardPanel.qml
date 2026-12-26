import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Bottom pill shown before the idle lock: countdown to the real hypridle
// lock time with dim phase, stay-awake/lock actions, then a compact
// "idle paused" state with its own countdown.
//
// Expressive animation hierarchy:
//  1. Container enter/exit — spring scale + fade (presence, interruptible).
//  2. State transitions — width micro-bounce + row crossfade (continuity).
//  3. Micro feedback — countdown chip tick + shared button hover/press.
PanelWindow {
    id: guard

    property string mode: "warning"
    property bool closing: false
    property bool grace: false
    property int warningLeft: 150
    property int warningSeconds: 150
    property int dimAfterWarn: 30
    property int inhibitLeft: 600
    property int inhibitSeconds: 600

    signal stayAwakeRequested()
    signal lockRequested()
    signal dismissRequested()

    readonly property bool warning: mode === "warning"
    readonly property int dimLeft: Math.max(0, dimAfterWarn - (warningSeconds - warningLeft))

    function formatCountdown(seconds) {
        const value = Math.max(0, seconds);
        if (value < 60) return `${value}s`;
        return `${Math.floor(value / 60)}:${String(value % 60).padStart(2, "0")}`;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:idleguard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: 110

    mask: Region {
        item: pill
    }

    // Keeping this window open is what keeps the inhibitor alive.
    IdleInhibitor {
        window: guard
        enabled: guard.mode === "inhibited"
    }

    property bool entered: false

    Component.onCompleted: {
        keyCatcher.forceActiveFocus();
        enterTimer.start();
    }

    Timer {
        id: enterTimer
        interval: 16
        onTriggered: guard.entered = true
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                guard.dismissRequested();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (guard.warning) guard.stayAwakeRequested();
                else guard.dismissRequested();
                event.accepted = true;
            } else if (event.key === Qt.Key_L && guard.warning) {
                guard.lockRequested();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        id: pill
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 26
        }
        width: contentRow.implicitWidth + 48
        height: 56
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        opacity: guard.entered && !guard.closing ? 1 : 0
        scale: guard.entered && !guard.closing ? 1 : 0.94

        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }
        Behavior on scale {
            SpringAnimation { spring: 3.5; damping: 0.55 }
        }
        Behavior on width {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: 12

            // Warning: countdown before the session locks.
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 12
                opacity: guard.warning ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    points: 6
                    icon: "visibility"
                    containerColor: Appearance.m3colors.m3tertiaryContainer
                    iconColor: Appearance.m3colors.m3onTertiaryContainer
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    StyledText {
                        text: "Still there?"
                        font.pixelSize: 14
                        font.weight: 800
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        text: guard.grace
                            ? "Activity detected · warning paused"
                            : guard.dimLeft > 0
                                ? `Dimming in ${guard.dimLeft}s`
                                : "Screen dimmed · locking soon"
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                Rectangle {
                    id: warningChip
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: warningCount.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: Appearance.m3colors.m3tertiaryContainer

                    StyledText {
                        id: warningCount
                        anchors.centerIn: parent
                        text: guard.grace ? "Paused" : guard.formatCountdown(guard.warningLeft)
                        font.pixelSize: 12
                        font.weight: 800
                        color: Appearance.m3colors.m3onTertiaryContainer
                    }
                }

                SequentialAnimation {
                    id: chipTick
                    NumberAnimation {
                        target: warningChip
                        property: "scale"
                        to: 1.06
                        duration: 90
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: warningChip
                        property: "scale"
                        to: 1
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.microBounce
                    }
                }

                Connections {
                    target: guard
                    function onWarningLeftChanged() {
                        if (!guard.grace) chipTick.start();
                    }
                }

                M3Button {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Stay awake"
                    icon: "coffee"
                    variant: "filled"
                    buttonHeight: 38
                    iconSize: 16
                    labelSize: 12
                    onClicked: guard.stayAwakeRequested()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    icon: "lock"
                    variant: "tonal"
                    label: "Lock now"
                    onClicked: guard.lockRequested()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    icon: "close"
                    label: "Dismiss"
                    onClicked: guard.dismissRequested()
                }
            }

            // Inhibited: compact countdown with a cancel action.
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 12
                opacity: guard.warning ? 0 : 1
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 34
                    points: 4
                    icon: "coffee"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    StyledText {
                        text: "Idle paused"
                        font.pixelSize: 14
                        font.weight: 800
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        text: "Stay awake inhibitor active"
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: inhibitCount.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: Appearance.m3colors.m3primaryContainer

                    StyledText {
                        id: inhibitCount
                        anchors.centerIn: parent
                        text: guard.formatCountdown(guard.inhibitLeft)
                        font.pixelSize: 12
                        font.weight: 800
                        color: Appearance.m3colors.m3onPrimaryContainer
                    }
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    icon: "close"
                    variant: "tonal"
                    label: "Cancel idle inhibition"
                    onClicked: guard.dismissRequested()
                }
            }
        }
    }
}

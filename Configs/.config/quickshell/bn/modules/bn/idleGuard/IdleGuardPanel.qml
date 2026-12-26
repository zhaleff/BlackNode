import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Bottom pill shown before the idle lock: expressive countdown with
// stay-awake/lock actions, then a compact "idle paused" state with its own
// countdown. Determinate progress communicates remaining time at a glance.
PanelWindow {
    id: guard

    property string mode: "warning"
    property int warningLeft: 30
    property int inhibitLeft: 600
    property int warningTotal: 30
    property int inhibitTotal: 600

    signal stayAwakeRequested()
    signal lockRequested()
    signal dismissRequested()

    readonly property bool warning: mode === "warning"

    function inhibitLabel() {
        const value = Math.max(0, inhibitLeft);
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
    implicitHeight: 120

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
        width: contentColumn.implicitWidth + 48
        height: 66
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        opacity: guard.entered ? 1 : 0
        scale: guard.entered ? 1 : 0.94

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

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                leftMargin: 24
                rightMargin: 24
                topMargin: 12
                bottomMargin: 12
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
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
                            text: "Locking soon"
                            font.pixelSize: 11
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: warningCount.implicitWidth + 20
                        implicitHeight: 28
                        radius: 14
                        color: Appearance.m3colors.m3tertiaryContainer

                        StyledText {
                            id: warningCount
                            anchors.centerIn: parent
                            text: `${guard.warningLeft}s`
                            font.pixelSize: 12
                            font.weight: 800
                            color: Appearance.m3colors.m3onTertiaryContainer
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
                            text: guard.inhibitLabel()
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

            StyledProgressBar {
                Layout.fillWidth: true
                Layout.preferredHeight: 4
                value: guard.warning
                    ? Math.max(0, guard.warningLeft / Math.max(1, guard.warningTotal))
                    : Math.max(0, guard.inhibitLeft / Math.max(1, guard.inhibitTotal))
                valueBarHeight: 4
                valueBarGap: 6
                highlightColor: guard.warning
                    ? Appearance.m3colors.m3tertiary
                    : Appearance.m3colors.m3primary
                trackColor: guard.warning
                    ? Appearance.m3colors.m3tertiaryContainer
                    : Appearance.m3colors.m3secondaryContainer
            }
        }
    }
}

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Bottom pill shown before the idle lock: countdown with stay-awake/lock
// actions, then a compact "idle inhibited" state with its own countdown.
PanelWindow {
    id: guard

    property string mode: "warning"
    property int warningLeft: 30
    property int inhibitLeft: 600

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
    implicitHeight: 110

    mask: Region {
        item: pill
    }

    // Keeping this window open is what keeps the inhibitor alive.
    IdleInhibitor {
        window: guard
        enabled: guard.mode === "inhibited"
    }

    Component.onCompleted: {
        keyCatcher.forceActiveFocus();
        intro.start();
    }

    ParallelAnimation {
        id: intro
        NumberAnimation {
            target: pill
            property: "opacity"
            to: 1
            duration: 220
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pill
            property: "scale"
            to: 1
            duration: 320
            easing.type: Easing.OutBack
        }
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
        width: contentRow.implicitWidth + 24
        height: 52
        radius: 26
        color: Appearance.withAlpha(Appearance.m3colors.m3surfaceContainerHigh, 0.96)
        opacity: 0
        scale: 0.96

        Behavior on width {
            NumberAnimation {
                duration: 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: 10

            // Warning: countdown before the session locks.
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 10
                opacity: guard.warning ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 34
                    points: 6
                    icon: "visibility"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    StyledText {
                        text: "Still there?"
                        font.pixelSize: 13
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        text: `Locking in ${guard.warningLeft} s`
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                M3Button {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Stay awake"
                    icon: "coffee"
                    variant: "tonal"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    onClicked: guard.stayAwakeRequested()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 17
                    icon: "lock"
                    label: "Lock now"
                    onClicked: guard.lockRequested()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 17
                    icon: "close"
                    label: "Dismiss"
                    onClicked: guard.dismissRequested()
                }
            }

            // Inhibited: compact countdown with a cancel action.
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 10
                opacity: guard.warning ? 0 : 1
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 30
                    points: 4
                    icon: "coffee"
                    containerColor: Appearance.m3colors.m3secondaryContainer
                    iconColor: Appearance.m3colors.m3onSecondaryContainer
                }

                StyledText {
                    text: `Idle inhibited · ${guard.inhibitLabel()}`
                    font.pixelSize: 12
                    font.weight: 600
                    color: Appearance.m3colors.m3onSurface
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 17
                    icon: "close"
                    label: "Cancel idle inhibition"
                    onClicked: guard.dismissRequested()
                }
            }
        }
    }
}

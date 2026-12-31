import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Idle toolbar opened from the Waybar idle module: one M3E surface below
 * the bar with unified stay-awake modes and the IdleGuard lock/dismiss
 * actions. Selecting a mode applies it and closes the toolbar; the
 * persistent inhibitor lives in IdleGuard and is mirrored by Waybar.
 *
 * Hierarchy:
 *  1. Container: PanelSurface spring pop + fade, transparent outside
 *     scrim that closes on outside click, Escape to dismiss.
 *  2. Status header: cookie badge + current idle mode summary.
 *  3. Mode selector: equal-width pill group (Off / 15m / 30m / 1h / ∞).
 *  4. Actions: Lock now, plus Dismiss only while a warning is active.
 */
PanelWindow {
    id: root

    signal closeFinished()
    signal inhibitRequested(int seconds)
    signal lockRequested()
    signal dismissWarningRequested()

    property bool ready: false
    property bool closing: false
    property int inhibitDuration: 0
    property int inhibitLeft: 0
    property bool warningActive: false
    property int lockTimeout: 420

    readonly property bool inhibiting: root.inhibitDuration !== 0
    readonly property int minutesLeft: Math.max(1, Math.ceil(root.inhibitLeft / 60))
    readonly property string statusSubtitle: {
        if (root.inhibitDuration < 0) return "Stay awake · Always on";
        if (root.inhibitDuration > 0) return `Stay awake · ${root.minutesLeft} min left`;
        if (root.warningActive) return "Warning active · Locking soon";
        return `Idle active · Locks in ${Math.max(1, Math.round(root.lockTimeout / 60))} min`;
    }

    readonly property var modes: [
        { label: "Off", seconds: 0 },
        { label: "15m", seconds: 900 },
        { label: "30m", seconds: 1800 },
        { label: "1h", seconds: 3600 },
        { label: "∞", seconds: -1 }
    ]

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function formatDuration(seconds) {
        if (seconds < 0) return "∞";
        const value = Math.max(0, seconds);
        if (value < 60) return `${value}s`;
        return `${Math.floor(value / 60)}:${String(value % 60).padStart(2, "0")}`;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:idle-toolbar"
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

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.requestClose();
                event.accepted = true;
            }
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
        surfaceWidth: 360
        surfaceHeight: contentColumn.implicitHeight + 40
        surfaceRadius: 28
        surfaceColor: Appearance.m3colors.m3surface
        centerVertically: false
        topOffset: 52
        scrimOpacity: 0
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 14

            // 2. Status header.
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 40
                    points: 6
                    icon: root.inhibiting ? "coffee" : "schedule"
                    containerColor: root.inhibiting
                        ? Appearance.m3colors.m3primaryContainer
                        : Appearance.m3colors.m3secondaryContainer
                    iconColor: root.inhibiting
                        ? Appearance.m3colors.m3onPrimaryContainer
                        : Appearance.m3colors.m3onSecondaryContainer
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        text: "Idle & sleep"
                        font.pixelSize: 14
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.statusSubtitle
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.inhibiting
                    implicitWidth: statusPillText.implicitWidth + 16
                    implicitHeight: 26
                    radius: 13
                    color: Appearance.m3colors.m3primaryContainer

                    StyledText {
                        id: statusPillText
                        anchors.centerIn: parent
                        text: root.formatDuration(root.inhibitLeft)
                        font.pixelSize: 12
                        font.weight: 800
                        color: Appearance.m3colors.m3onPrimaryContainer
                    }
                }
            }

            // 3. Keep-awake mode selector.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    text: "Keep awake for"
                    font.pixelSize: 11
                    font.weight: 600
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.modes

                        delegate: Rectangle {
                            id: modeChip

                            required property var modelData
                            readonly property bool selected: root.inhibitDuration === modelData.seconds
                            readonly property bool hovered: chipHover.hovered

                            Layout.fillWidth: true
                            implicitHeight: 36
                            height: 36
                            radius: 18
                            color: selected
                                ? Appearance.m3colors.m3primaryContainer
                                : Appearance.m3colors.m3surfaceContainerHighest
                            border.width: selected ? 0 : 1
                            border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.7)
                            scale: chipMouse.pressed ? 0.95 : 1

                            Behavior on scale {
                                NumberAnimation { duration: 100 }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: 160
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.animationCurves.snappy
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Appearance.m3colors.m3onSurface
                                opacity: modeChip.hovered && !modeChip.selected ? 0.06 : 0

                                Behavior on opacity {
                                    NumberAnimation { duration: 120 }
                                }
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: modeChip.modelData.label
                                font.pixelSize: modeChip.modelData.label === "∞" ? 16 : 12
                                font.weight: modeChip.selected ? 700 : 600
                                color: modeChip.selected
                                    ? Appearance.m3colors.m3onPrimaryContainer
                                    : Appearance.m3colors.m3onSurfaceVariant
                            }

                            HoverHandler { id: chipHover }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.inhibitRequested(modeChip.modelData.seconds)
                            }

                            Accessible.role: Accessible.Button
                            Accessible.name: `Stay awake ${modeChip.modelData.label}`
                            Accessible.checkable: true
                            Accessible.checked: modeChip.selected
                        }
                    }
                }
            }

            // 4. Unified IdleGuard actions.
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3Button {
                    Layout.fillWidth: true
                    label: "Lock now"
                    icon: "lock"
                    variant: "tonal"
                    buttonHeight: 38
                    iconSize: 17
                    labelSize: 12
                    onClicked: root.lockRequested()
                }

                M3Button {
                    Layout.fillWidth: true
                    visible: root.warningActive
                    label: "Dismiss"
                    icon: "close"
                    variant: "outlined"
                    buttonHeight: 38
                    iconSize: 16
                    labelSize: 12
                    onClicked: root.dismissWarningRequested()
                }
            }
        }

        // 1px outline to match the IdleGuard warning pill surface.
        Rectangle {
            anchors.fill: parent
            radius: 28
            color: "transparent"
            border.width: 1
            border.color: Appearance.m3colors.m3outlineVariant
        }
    }
}

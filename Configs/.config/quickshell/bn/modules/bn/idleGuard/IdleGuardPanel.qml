import qs.modules.bn.idleGuard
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
//  1. Presence: pill spring scale 0.94 -> 1 + fade 180ms (interruptible).
//  2. State transitions: one state component mounted at a time (Loader), so
//     widths never overlap; pill color 280ms snappy, width 280ms
//     microBounce, new content fade-in 160ms.
//  3. Micro feedback: shared M3 hover/press 100-160ms. The countdown text
//     updates once per second with no scale or opacity pulse.
PanelWindow {
    id: guard

    property string mode: "warning"
    property bool closing: false
    property bool grace: false
    property int warningLeft: 100
    property int warningSeconds: 150
    property int dimAfterWarn: 30
    property int inhibitLeft: 600
    property int inhibitSeconds: 600
    property bool entered: false
    property real contentOpacity: 0

    signal stayAwakeRequested()
    signal lockRequested()
    signal dismissRequested()

    readonly property bool warning: mode === "warning"
    readonly property int dimLeft: Math.max(0, dimAfterWarn - (warningSeconds - warningLeft))
    readonly property string stateKey: !warning ? "inhibited" : (grace ? "grace" : "warning")
    readonly property color stateColor: stateKey === "warning"
        ? Appearance.m3colors.m3tertiaryContainer
        : stateKey === "grace"
            ? Appearance.m3colors.m3primaryContainer
            : Appearance.m3colors.m3secondaryContainer

    onStateKeyChanged: {
        guard.contentOpacity = 0;
        contentFade.restart();
    }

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

    Component.onCompleted: {
        keyCatcher.forceActiveFocus();
        enterTimer.start();
    }

    Timer {
        id: enterTimer
        interval: 16
        onTriggered: {
            guard.entered = true;
            contentFade.restart();
        }
    }

    NumberAnimation {
        id: contentFade
        target: guard
        property: "contentOpacity"
        to: 1
        duration: 160
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animationCurves.snappy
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

    Component {
        id: warningComponent

        IdleWarningContent {
            countdownLabel: guard.formatCountdown(guard.warningLeft)
            dimLeft: guard.dimLeft
            onStayAwakeRequested: guard.stayAwakeRequested()
            onLockRequested: guard.lockRequested()
            onDismissRequested: guard.dismissRequested()
        }
    }

    Component {
        id: graceComponent

        IdleGraceContent {
            onStayAwakeRequested: guard.stayAwakeRequested()
            onDismissRequested: guard.dismissRequested()
        }
    }

    Component {
        id: inhibitedComponent

        IdleInhibitedContent {
            countdownLabel: guard.formatCountdown(guard.inhibitLeft)
            onDismissRequested: guard.dismissRequested()
        }
    }

    Rectangle {
        id: pill
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 26
        }
        width: (contentLoader.item?.implicitWidth ?? 0) + 28
        height: 56
        radius: 28
        color: guard.stateColor
        opacity: guard.entered && !guard.closing ? 1 : 0
        scale: guard.entered && !guard.closing ? 1 : 0.94

        Behavior on color {
            ColorAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }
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

        Loader {
            id: contentLoader
            anchors.centerIn: parent
            opacity: guard.contentOpacity
            sourceComponent: guard.stateKey === "warning"
                ? warningComponent
                : guard.stateKey === "grace"
                    ? graceComponent
                    : inhibitedComponent
        }
    }
}

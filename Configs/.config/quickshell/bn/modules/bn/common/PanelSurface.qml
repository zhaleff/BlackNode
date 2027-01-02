import qs.modules.common
import QtQuick

// Shared panel surface: scrim, animated M3E container, Escape handling and
// a default content slot. Panels keep their own PanelWindow configuration.
Item {
    id: root

    property bool opened: true
    property real surfaceWidth: 820
    property real surfaceHeight: 680
    property real surfaceRadius: 28
    property color surfaceColor: Appearance.m3colors.m3surface
    property bool centerVertically: true
    property int topOffset: 52
    property real horizontalCenterOffset: 0
    property real scrimOpacity: 0.32
    property int enterDuration: 300
    property int exitDuration: 200
    property int fadeDuration: 180

    signal closeRequested()
    signal closed()

    default property alias content: contentItem.data

    property bool _wasOpened: false

    onOpenedChanged: {
        if (opened) {
            _wasOpened = true;
        } else if (_wasOpened) {
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: root.exitDuration + 20
        onTriggered: root.closed()
    }

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, root.scrimOpacity)
        opacity: root.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.fadeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: surface
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.horizontalCenterOffset
        y: root.centerVertically ? (parent.height - height) / 2 : root.topOffset
        width: root.surfaceWidth
        height: root.surfaceHeight
        radius: root.surfaceRadius
        color: root.surfaceColor
        clip: true
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.96

        Behavior on width {
            NumberAnimation {
                duration: root.opened ? root.enterDuration : root.exitDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.opened
                    ? Appearance.animationCurves.microBounce
                    : Appearance.animationCurves.snappy
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: root.opened ? root.enterDuration : root.exitDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.opened
                    ? Appearance.animationCurves.microBounce
                    : Appearance.animationCurves.snappy
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: root.opened ? root.enterDuration : root.exitDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.opened
                    ? Appearance.animationCurves.microBounce
                    : Appearance.animationCurves.snappy
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.fadeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.opened ? root.enterDuration : root.exitDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.opened
                    ? Appearance.animationCurves.microBounce
                    : Appearance.animationCurves.snappy
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: {}
        }

        Item {
            id: contentItem
            anchors.fill: parent
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: root.closeRequested()
    }
}

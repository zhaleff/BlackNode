import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// One calendar day: a cookie only when the day carries a date signal
// (today, selected or has tasks), so the month stays readable.
Item {
    id: root

    required property var day
    property bool selected: false

    signal activated(var date)

    readonly property bool hasTasks: (root.day.taskCount ?? 0) > 0
    readonly property bool decorated: root.selected || root.hasTasks || root.day.isToday

    implicitWidth: 54
    implicitHeight: 54
    scale: hoverHandler.hovered ? 1.05 : 1

    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    CookieShape {
        anchors.centerIn: parent
        width: 40
        height: 40
        visible: root.decorated
        points: root.selected ? 7 : root.day.isToday ? 6 : 4
        color: root.selected
            ? Appearance.m3colors.m3primary
            : root.day.isToday
                ? Appearance.m3colors.m3secondaryContainer
                : Appearance.withAlpha(Appearance.m3colors.m3primaryContainer, 0.75)
    }

    StyledText {
        anchors.centerIn: parent
        text: root.day.dayNumber
        font.pixelSize: 12
        font.weight: root.selected ? 700 : 500
        color: root.selected
            ? Appearance.m3colors.m3onPrimary
            : root.day.isToday
                ? Appearance.m3colors.m3onSecondaryContainer
                : root.hasTasks
                    ? Appearance.m3colors.m3onPrimaryContainer
                    : Appearance.m3colors.m3onSurface
        opacity: root.day.inMonth ? 1 : 0.35
    }

    Rectangle {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 2
        }
        visible: root.hasTasks && !root.selected
        width: 5
        height: 5
        radius: 2.5
        color: Appearance.m3colors.m3primary
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated(root.day.date)
    }
}

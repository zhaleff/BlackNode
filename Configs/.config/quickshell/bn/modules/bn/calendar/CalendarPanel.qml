import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.modules.bn.tasks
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
    property date cursor: new Date(new Date().getFullYear(), new Date().getMonth(), 1)
    property date selectedDate: new Date()

    readonly property var weekdayLabels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property var taskCounts: {
        const counts = {};
        for (const task of Tasks.tasks) {
            if (!task.dueTimestamp) continue;
            const key = root.dateKey(new Date(task.dueTimestamp));
            counts[key] = (counts[key] ?? 0) + 1;
        }
        return counts;
    }
    readonly property var monthDays: {
        const first = new Date(root.cursor.getFullYear(), root.cursor.getMonth(), 1);
        const lead = (first.getDay() + 6) % 7; // Monday first
        const start = new Date(first);
        start.setDate(1 - lead);
        const today = new Date();
        const cells = [];
        for (let i = 0; i < 42; i++) {
            const date = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
            cells.push({
                date: date,
                dayNumber: date.getDate(),
                inMonth: date.getMonth() === root.cursor.getMonth(),
                isToday: root.sameDay(date, today),
                taskCount: root.taskCounts[root.dateKey(date)] ?? 0
            });
        }
        return cells;
    }
    readonly property var selectedTasks: {
        return Tasks.tasks
            .filter(task => task.dueTimestamp > 0
                && root.sameDay(new Date(task.dueTimestamp), root.selectedDate))
            .sort((a, b) => a.dueTimestamp - b.dueTimestamp);
    }

    function dateKey(date) {
        return `${date.getFullYear()}-${date.getMonth()}-${date.getDate()}`;
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate();
    }

    function previousMonth() {
        root.cursor = new Date(root.cursor.getFullYear(), root.cursor.getMonth() - 1, 1);
    }

    function nextMonth() {
        root.cursor = new Date(root.cursor.getFullYear(), root.cursor.getMonth() + 1, 1);
    }

    function goToday() {
        const today = new Date();
        root.cursor = new Date(today.getFullYear(), today.getMonth(), 1);
        root.selectedDate = today;
    }

    function selectDate(date) {
        root.selectedDate = date;
        if (date.getMonth() !== root.cursor.getMonth() || date.getFullYear() !== root.cursor.getFullYear())
            root.cursor = new Date(date.getFullYear(), date.getMonth(), 1);
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:calendar"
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

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: Math.min(parent.width - 64, 900)
        surfaceHeight: Math.min(parent.height - 100, 540)
        opened: root.ready && !root.closing
        onCloseRequested: {
            if (eventForm.opened) {
                eventForm.close();
                return;
            }
            root.requestClose();
        }
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 18

            PanelHeader {
                title: "Calendar"
                subtitle: Qt.formatDate(new Date(), "dddd, MMM d")
                icon: "calendar_month"
                iconPoints: 7 // M3E Cookie7Sided

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close calendar"
                    onClicked: root.requestClose()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 3
                    radius: 24
                    color: Appearance.m3colors.m3surfaceContainerLow
                    border.width: 1
                    border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.25)

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 14
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            M3IconButton {
                                implicitWidth: 32
                                implicitHeight: 32
                                iconSize: 18
                                icon: "chevron_left"
                                variant: "surface"
                                label: "Previous month"
                                onClicked: root.previousMonth()
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: Qt.formatDate(root.cursor, "MMMM yyyy")
                                font.pixelSize: 18
                                font.weight: 700
                                elide: Text.ElideRight
                                color: Appearance.m3colors.m3onSurface
                            }

                            M3IconButton {
                                implicitWidth: 32
                                implicitHeight: 32
                                iconSize: 18
                                icon: "chevron_right"
                                variant: "surface"
                                label: "Next month"
                                onClicked: root.nextMonth()
                            }

                            M3Button {
                                label: "Today"
                                variant: "text"
                                buttonHeight: 30
                                labelSize: 11
                                onClicked: root.goToday()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Repeater {
                                model: root.weekdayLabels

                                delegate: StyledText {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    font.pixelSize: 10
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                    opacity: 0.7
                                }
                            }
                        }

                        Grid {
                            id: dayGrid
                            Layout.fillWidth: true
                            columns: 7

                            Repeater {
                                model: root.monthDays

                                delegate: DayCell {
                                    required property var modelData
                                    width: dayGrid.width / 7
                                    height: 54
                                    day: modelData
                                    selected: root.sameDay(modelData.date, root.selectedDate)
                                    onActivated: date => root.selectDate(date)
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 2
                    radius: 24
                    color: Appearance.m3colors.m3surfaceContainerLow
                    border.width: 1
                    border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.25)

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 14
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Item {
                                width: 44
                                height: 44

                                CookieShape {
                                    anchors.fill: parent
                                    points: 7
                                    color: Appearance.m3colors.m3primaryContainer
                                }

                                StyledText {
                                    anchors.centerIn: parent
                                    text: root.selectedDate.getDate()
                                    font.pixelSize: 16
                                    font.weight: 700
                                    color: Appearance.m3colors.m3onPrimaryContainer
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                StyledText {
                                    Layout.fillWidth: true
                                    text: Qt.formatDate(root.selectedDate, "dddd")
                                    font.pixelSize: 16
                                    font.weight: 600
                                    elide: Text.ElideRight
                                    color: Appearance.m3colors.m3onSurface
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: Qt.formatDate(root.selectedDate, "MMMM yyyy")
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }
                            }

                            M3IconButton {
                                implicitWidth: 32
                                implicitHeight: 32
                                iconSize: 18
                                icon: "add"
                                variant: "tonal"
                                label: "Add event"
                                onClicked: {
                                    const date = root.selectedDate;
                                    eventForm.openAt(new Date(date.getFullYear(), date.getMonth(), date.getDate(), 9, 0).getTime());
                                }
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `${root.selectedTasks.length} task${root.selectedTasks.length === 1 ? "" : "s"} with a due date`
                            font.pixelSize: 11
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: agendaList
                                PanelWheelHandler { flickable: agendaList }
                                anchors.fill: parent
                                clip: true
                                spacing: 2
                                boundsBehavior: Flickable.StopAtBounds
                                model: root.selectedTasks

                                delegate: Rectangle {
                                    id: agendaRow
                                    required property var modelData

                                    width: ListView.view.width
                                    height: 48
                                    radius: 14
                                    color: agendaHover.hovered
                                        ? Appearance.m3colors.m3surfaceContainerHigh
                                        : "transparent"

                                    Behavior on color {
                                        ColorAnimation { duration: 140 }
                                    }

                                    HoverHandler {
                                        id: agendaHover
                                    }

                                    RowLayout {
                                        anchors {
                                            fill: parent
                                            leftMargin: 6
                                            rightMargin: 10
                                        }
                                        spacing: 8

                                        M3IconButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            implicitWidth: 32
                                            implicitHeight: 32
                                            iconSize: 18
                                            icon: agendaRow.modelData.done ? "check_circle" : "radio_button_unchecked"
                                            variant: agendaRow.modelData.done ? "tonal" : "standard"
                                            label: agendaRow.modelData.done ? "Mark as pending" : "Mark as done"
                                            onClicked: Tasks.toggle(agendaRow.modelData.id)
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: agendaRow.modelData.title
                                                font.pixelSize: 13
                                                font.weight: 600
                                                font.strikeout: agendaRow.modelData.done
                                                elide: Text.ElideRight
                                                color: agendaRow.modelData.done
                                                    ? Appearance.m3colors.m3onSurfaceVariant
                                                    : Appearance.m3colors.m3onSurface
                                                opacity: agendaRow.modelData.done ? 0.6 : 1
                                            }

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: Qt.formatDateTime(new Date(agendaRow.modelData.dueTimestamp), "hh:mm")
                                                font.pixelSize: 10
                                                color: Appearance.m3colors.m3onSurfaceVariant
                                            }
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width
                                visible: root.selectedTasks.length === 0
                                spacing: 10

                                M3CookieBadge {
                                    Layout.alignment: Qt.AlignHCenter
                                    size: 56
                                    points: 4
                                    icon: "event_available"
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "No tasks this day"
                                    font.pixelSize: 14
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurface
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Tasks with a due date show up here"
                                    font.pixelSize: 11
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }
        }
        TaskFormDialog {
            id: eventForm
            anchors.fill: parent
            onSaved: payload => {
                if (payload.id === -1) Tasks.add(payload);
                else Tasks.update(payload.id, payload);
            }
        }

    }
}

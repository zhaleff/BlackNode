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
    property date now: new Date()
    property date cursor: new Date(new Date().getFullYear(), new Date().getMonth(), 1)
    property date selectedDate: new Date()
    property bool showDone: true

    readonly property var weekdayLabels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property bool selectedIsToday: root.sameDay(root.selectedDate, root.now)
    readonly property bool selectedIsPast: root.dayOrdinal(root.selectedDate) < root.dayOrdinal(root.now)
    readonly property bool onToday: root.selectedIsToday
        && root.cursor.getMonth() === root.now.getMonth()
        && root.cursor.getFullYear() === root.now.getFullYear()
    readonly property var taskDays: {
        const days = {};
        for (const task of Tasks.tasks) {
            if (!task.dueTimestamp) continue;
            const key = root.dateKey(new Date(task.dueTimestamp));
            const bucket = days[key] ?? { pending: 0, done: 0, overdue: 0 };
            if (task.done) {
                bucket.done += 1;
            } else {
                bucket.pending += 1;
                if (task.dueTimestamp < root.now.getTime()) bucket.overdue += 1;
            }
            days[key] = bucket;
        }
        return days;
    }
    readonly property var monthDays: {
        const first = new Date(root.cursor.getFullYear(), root.cursor.getMonth(), 1);
        const lead = (first.getDay() + 6) % 7; // Monday first
        const start = new Date(first);
        start.setDate(1 - lead);
        const cells = [];
        for (let i = 0; i < 42; i++) {
            const date = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
            const bucket = root.taskDays[root.dateKey(date)] ?? { pending: 0, done: 0, overdue: 0 };
            cells.push({
                date: date,
                dayNumber: date.getDate(),
                inMonth: date.getMonth() === root.cursor.getMonth(),
                isToday: root.sameDay(date, root.now),
                pendingCount: bucket.pending,
                doneCount: bucket.done,
                overdueCount: bucket.overdue
            });
        }
        return cells;
    }
    readonly property var overdueTasks: {
        if (!root.selectedIsToday) return [];
        return Tasks.tasks
            .filter(task => task.dueTimestamp > 0
                && !task.done
                && task.dueTimestamp < root.now.getTime())
            .sort((a, b) => a.dueTimestamp - b.dueTimestamp);
    }
    readonly property var dayTasks: {
        return Tasks.tasks
            .filter(task => task.dueTimestamp > 0
                && root.sameDay(new Date(task.dueTimestamp), root.selectedDate))
            .sort((a, b) => a.dueTimestamp - b.dueTimestamp);
    }
    readonly property var selectedDayData: root.taskDays[root.dateKey(root.selectedDate)]
        ?? { pending: 0, done: 0, overdue: 0 }
    readonly property int selectedPendingCount: root.selectedDayData.pending
    readonly property int selectedDoneCount: root.selectedDayData.done
    readonly property int selectedOverdueCount: root.selectedIsToday
        ? root.overdueTasks.length
        : root.selectedDayData.overdue
    readonly property var agendaModel: {
        const items = [];
        const overdueIds = new Set();
        if (root.selectedIsToday) {
            for (const task of root.overdueTasks) {
                overdueIds.add(task.id);
                items.push({ kind: "overdue", task: task });
            }
        }
        const pending = root.dayTasks.filter(task => !overdueIds.has(task.id) && !task.done);
        const done = root.showDone
            ? root.dayTasks.filter(task => !overdueIds.has(task.id) && task.done)
            : [];
        for (const task of pending) items.push({ kind: "task", task: task });
        for (const task of done) items.push({ kind: "task", task: task });
        return items;
    }
    readonly property var nextTask: {
        if (root.selectedIsPast) return null;
        const pending = root.dayTasks.filter(task => {
            if (task.done) return false;
            if (root.selectedIsToday && task.dueTimestamp < root.now.getTime()) return false;
            return true;
        });
        return pending.length > 0 ? pending[0] : null;
    }
    readonly property string nextTaskLabel: {
        if (!root.nextTask) return "";
        return `Next: ${Qt.formatDateTime(new Date(root.nextTask.dueTimestamp), "hh:mm")} · ${root.relativeDue(root.nextTask.dueTimestamp)}`;
    }
    readonly property string selectedTitle: root.relativeDayLabel(root.selectedDate)
    readonly property string selectedSubtitle: {
        const diff = root.dayOrdinal(root.selectedDate) - root.dayOrdinal(root.now);
        if (Math.abs(diff) <= 1) return Qt.formatDate(root.selectedDate, "dddd, MMMM d");
        return Qt.formatDate(root.selectedDate, "MMMM d, yyyy");
    }

    function dateKey(date) {
        return `${date.getFullYear()}-${date.getMonth()}-${date.getDate()}`;
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate();
    }

    function dayOrdinal(date) {
        return Math.floor(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000);
    }

    function relativeDayLabel(date) {
        const diff = root.dayOrdinal(date) - root.dayOrdinal(root.now);
        if (diff === 0) return "Today";
        if (diff === 1) return "Tomorrow";
        if (diff === -1) return "Yesterday";
        return Qt.formatDate(date, "dddd");
    }

    function relativeDue(timestamp) {
        const diff = timestamp - root.now.getTime();
        if (diff <= 0) return "overdue";
        const totalMinutes = Math.ceil(diff / 60000);
        if (totalMinutes < 60) return `in ${totalMinutes} min`;
        const hours = Math.floor(totalMinutes / 60);
        if (hours < 24) {
            const minutes = totalMinutes % 60;
            return minutes > 0 ? `in ${hours}h ${minutes}m` : `in ${hours}h`;
        }
        return `in ${Math.round(hours / 24)}d`;
    }

    function openNewTask() {
        const date = root.selectedDate;
        if (root.sameDay(date, root.now)) {
            const endOfDay = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 23, 59, 0, 0);
            let target = new Date(root.now.getTime() + 60 * 60000);
            target.setSeconds(0, 0);
            if (target.getTime() > endOfDay.getTime()) target = endOfDay;
            if (target.getTime() <= root.now.getTime()) target = endOfDay;
            eventForm.openAt(target.getTime());
            return;
        }
        const target = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 9, 0, 0, 0);
        eventForm.openAt(target.getTime());
    }

    function moveToToday(task) {
        const due = new Date(task.dueTimestamp);
        const endOfDay = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate(), 23, 59, 0, 0);
        let target = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate(),
            due.getHours(), due.getMinutes(), 0, 0);
        if (target.getTime() <= root.now.getTime()) {
            const nextHour = new Date(root.now.getTime());
            nextHour.setMinutes(0, 0, 0);
            nextHour.setHours(nextHour.getHours() + 1);
            target = nextHour.getTime() < endOfDay.getTime() ? nextHour : endOfDay;
        }
        if (target.getTime() <= root.now.getTime()) target = endOfDay;
        Tasks.update(task.id, {
            title: task.title,
            notes: task.notes,
            dueTimestamp: target.getTime(),
            remindBeforeMinutes: task.remindBeforeMinutes
        });
    }

    function previousMonth() {
        root.cursor = new Date(root.cursor.getFullYear(), root.cursor.getMonth() - 1, 1);
    }

    function nextMonth() {
        root.cursor = new Date(root.cursor.getFullYear(), root.cursor.getMonth() + 1, 1);
    }

    function goToday() {
        const today = new Date();
        root.now = today;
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

    onCursorChanged: if (root.ready) monthFade.restart()
    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    SequentialAnimation {
        id: monthFade
        NumberAnimation {
            target: dayGrid
            property: "opacity"
            to: 0.35
            duration: 70
        }
        NumberAnimation {
            target: dayGrid
            property: "opacity"
            to: 1
            duration: 190
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
        }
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
                subtitle: Qt.formatDate(root.now, "dddd, MMM d")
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
                                enabled: !root.onToday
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
                                    color: root.selectedIsToday
                                        ? Appearance.m3colors.m3primaryContainer
                                        : Appearance.m3colors.m3secondaryContainer
                                }

                                StyledText {
                                    anchors.centerIn: parent
                                    text: root.selectedDate.getDate()
                                    font.pixelSize: 16
                                    font.weight: 700
                                    color: root.selectedIsToday
                                        ? Appearance.m3colors.m3onPrimaryContainer
                                        : Appearance.m3colors.m3onSecondaryContainer
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                StyledText {
                                    Layout.fillWidth: true
                                    text: root.selectedTitle
                                    font.pixelSize: 18
                                    font.weight: 700
                                    elide: Text.ElideRight
                                    color: Appearance.m3colors.m3onSurface
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: root.selectedSubtitle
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
                                label: "Add task"
                                onClicked: root.openNewTask()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            M3CountChip {
                                icon: "radio_button_unchecked"
                                text: `${root.selectedPendingCount} pending`
                            }

                            M3CountChip {
                                icon: "check_circle"
                                text: `${root.selectedDoneCount} done`
                            }

                            M3CountChip {
                                visible: root.selectedOverdueCount > 0
                                icon: "error"
                                text: `${root.selectedOverdueCount} overdue`
                                containerColor: Appearance.m3colors.m3errorContainer
                                contentColor: Appearance.m3colors.m3onErrorContainer
                            }

                            Item { Layout.fillWidth: true }

                            M3Button {
                                visible: root.selectedDoneCount > 0
                                label: root.showDone ? "Hide done" : "Show done"
                                variant: "text"
                                buttonHeight: 28
                                labelSize: 10
                                onClicked: root.showDone = !root.showDone
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            visible: root.nextTask !== null

                            MaterialSymbol {
                                text: "schedule"
                                iconSize: 14
                                color: Appearance.m3colors.m3primary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.nextTaskLabel
                                font.pixelSize: 11
                                font.weight: 600
                                color: Appearance.m3colors.m3primary
                                elide: Text.ElideRight
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: agendaList
                                PanelWheelHandler { flickable: agendaList }
                                anchors.fill: parent
                                clip: true
                                spacing: 4
                                boundsBehavior: Flickable.StopAtBounds
                                model: root.agendaModel

                                delegate: Rectangle {
                                    id: agendaRow
                                    required property var modelData
                                    readonly property var task: modelData.task
                                    readonly property bool isOverdue: modelData.kind === "overdue"
                                    readonly property bool isNext: !task.done && !isOverdue && root.nextTask !== null && task.id === root.nextTask.id

                                    width: ListView.view.width
                                    height: isOverdue ? 58 : 50
                                    radius: 16
                                    color: isOverdue
                                        ? Appearance.m3colors.m3errorContainer
                                        : isNext
                                            ? Appearance.m3colors.m3primaryContainer
                                            : agendaHover.hovered
                                                ? Appearance.m3colors.m3surfaceContainerHigh
                                                : "transparent"
                                    border.width: isOverdue ? 1 : 0
                                    border.color: isOverdue
                                        ? Appearance.withAlpha(Appearance.m3colors.m3error, 0.25)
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
                                            rightMargin: 8
                                        }
                                        spacing: 6

                                        M3IconButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            implicitWidth: 32
                                            implicitHeight: 32
                                            iconSize: 18
                                            icon: agendaRow.task.done ? "check_circle" : "radio_button_unchecked"
                                            variant: agendaRow.task.done ? "tonal" : "standard"
                                            foregroundColor: agendaRow.isNext
                                                ? Appearance.m3colors.m3onPrimaryContainer
                                                : agendaRow.isOverdue
                                                    ? Appearance.m3colors.m3onErrorContainer
                                                    : "transparent"
                                            label: agendaRow.task.done ? "Mark as pending" : "Mark as done"
                                            onClicked: Tasks.toggle(agendaRow.task.id)
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: agendaRow.task.title
                                                font.pixelSize: 13
                                                font.weight: 600
                                                font.strikeout: agendaRow.task.done
                                                elide: Text.ElideRight
                                                color: agendaRow.isOverdue
                                                    ? Appearance.m3colors.m3onErrorContainer
                                                    : agendaRow.isNext
                                                        ? Appearance.m3colors.m3onPrimaryContainer
                                                        : agendaRow.task.done
                                                            ? Appearance.m3colors.m3onSurfaceVariant
                                                            : Appearance.m3colors.m3onSurface
                                                opacity: agendaRow.task.done ? 0.6 : 1
                                            }

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: agendaRow.isOverdue
                                                    ? `Overdue · ${Qt.formatDateTime(new Date(agendaRow.task.dueTimestamp), "MMM d · hh:mm")}`
                                                    : Qt.formatDateTime(new Date(agendaRow.task.dueTimestamp), "hh:mm")
                                                font.pixelSize: 10
                                                color: agendaRow.isOverdue
                                                    ? Appearance.withAlpha(Appearance.m3colors.m3onErrorContainer, 0.8)
                                                    : agendaRow.isNext
                                                        ? Appearance.withAlpha(Appearance.m3colors.m3onPrimaryContainer, 0.78)
                                                        : Appearance.m3colors.m3onSurfaceVariant
                                            }
                                        }

                                        M3Button {
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: agendaRow.isOverdue
                                            label: "Move to today"
                                            icon: "today"
                                            variant: "tonal"
                                            buttonHeight: 28
                                            labelSize: 10
                                            iconSize: 14
                                            onClicked: root.moveToToday(agendaRow.task)
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width
                                visible: root.agendaModel.length === 0
                                spacing: 10

                                M3CookieBadge {
                                    Layout.alignment: Qt.AlignHCenter
                                    size: 56
                                    points: 4
                                    icon: root.selectedDoneCount > 0 && !root.showDone ? "task_alt" : "event_available"
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.selectedDoneCount > 0 && !root.showDone
                                        ? "No pending tasks"
                                        : "No tasks this day"
                                    font.pixelSize: 14
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurface
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.selectedDoneCount > 0 && !root.showDone
                                        ? "Completed tasks are hidden"
                                        : "Tasks with a due date show up here"
                                    font.pixelSize: 11
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }

                                M3Button {
                                    Layout.alignment: Qt.AlignHCenter
                                    label: "Add task"
                                    icon: "add"
                                    variant: "tonal"
                                    buttonHeight: 34
                                    labelSize: 12
                                    onClicked: root.openNewTask()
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

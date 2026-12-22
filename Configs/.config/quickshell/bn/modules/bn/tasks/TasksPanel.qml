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
    property int tabIndex: 0
    property string query: ""
    property bool formOpen: false
    property bool modalActive: false
    property int editingId: -1
    property string reminderMode: "none"
    property string customTime: ""
    property string customDate: ""
    property string formError: ""

    readonly property var tabItems: [
        { label: "Pending" },
        { label: "Completed" }
    ]
    readonly property var visibleTasks: {
        const base = root.tabIndex === 0 ? Tasks.pending : Tasks.completed;
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0) return base;
        return base.filter(task => `${task.title} ${task.notes}`.toLowerCase().includes(needle));
    }

    function pad(value) {
        return String(value).padStart(2, "0");
    }

    function toDateInput(timestamp) {
        if (!timestamp) return "";
        const date = new Date(timestamp);
        return `${date.getFullYear()}-${root.pad(date.getMonth() + 1)}-${root.pad(date.getDate())}`;
    }

    function toTimeInput(timestamp) {
        if (!timestamp) return "";
        const date = new Date(timestamp);
        return `${root.pad(date.getHours())}:${root.pad(date.getMinutes())}`;
    }

    function formatDue(timestamp) {
        const date = new Date(timestamp);
        const now = new Date();
        const time = `${root.pad(date.getHours())}:${root.pad(date.getMinutes())}`;
        if (date.toDateString() === now.toDateString()) return `Today ${time}`;
        const tomorrow = new Date(now);
        tomorrow.setDate(now.getDate() + 1);
        if (date.toDateString() === tomorrow.toDateString()) return `Tomorrow ${time}`;
        return `${date.getDate()}/${date.getMonth() + 1} ${time}`;
    }

    function isOverdue(timestamp) {
        return timestamp > 0 && timestamp < Date.now();
    }

    function isSoon(timestamp) {
        return timestamp > 0 && timestamp - Date.now() <= Tasks.soonMinutes * 60000;
    }

    function requestClose() {
        root.closeForm();
        root.closing = true;
    }

    function handleCloseRequest() {
        if (root.formOpen) {
            root.closeForm();
            return;
        }
        root.requestClose();
    }

    function closeForm() {
        root.formOpen = false;
        root.editingId = -1;
        root.formError = "";
    }

    function openNew() {
        root.editingId = -1;
        titleField.text = "";
        notesField.text = "";
        root.reminderMode = "none";
        root.customTime = "";
        root.customDate = "";
        root.formError = "";
        root.formOpen = true;
        titleField.forceFocus();
    }

    function openEdit(task) {
        root.editingId = task.id;
        titleField.text = task.title;
        notesField.text = task.notes;
        const preset = root.presetFor(task.dueTimestamp);
        root.reminderMode = preset.mode;
        root.customTime = preset.time;
        root.customDate = preset.date;
        customField.text = preset.time;
        root.formError = "";
        root.formOpen = true;
        titleField.forceFocus();
    }

    function presetFor(timestamp) {
        if (!timestamp) return { mode: "none", time: "", date: "" };
        const time = root.toTimeInput(timestamp);
        const date = root.toDateInput(timestamp);
        const now = new Date();
        const today = new Date();
        today.setHours(18, 0, 0, 0);
        const tomorrow = new Date();
        tomorrow.setDate(now.getDate() + 1);
        tomorrow.setHours(9, 0, 0, 0);
        if (Math.abs(timestamp - today.getTime()) < 60000) return { mode: "today", time, date };
        if (Math.abs(timestamp - tomorrow.getTime()) < 60000) return { mode: "tomorrow", time, date };
        return { mode: "custom", time, date };
    }

    function selectReminder(mode) {
        root.reminderMode = mode;
        if (mode === "custom" && root.customTime.length === 0) {
            const date = new Date(Date.now() + 3600000);
            root.customTime = `${root.pad(date.getHours())}:${root.pad(date.getMinutes())}`;
            root.customDate = "";
        }
        if (mode === "custom") customField.text = root.customTime;
    }

    function computeDue() {
        const now = new Date();
        if (root.reminderMode === "none") return { ok: true, timestamp: 0 };
        if (root.reminderMode === "30m") return { ok: true, timestamp: now.getTime() + 30 * 60000 };
        if (root.reminderMode === "1h") return { ok: true, timestamp: now.getTime() + 60 * 60000 };
        if (root.reminderMode === "today") {
            const date = new Date();
            date.setHours(18, 0, 0, 0);
            return { ok: true, timestamp: date.getTime() };
        }
        if (root.reminderMode === "tomorrow") {
            const date = new Date();
            date.setDate(date.getDate() + 1);
            date.setHours(9, 0, 0, 0);
            return { ok: true, timestamp: date.getTime() };
        }

        const match = root.customTime.trim().match(/^(\d{1,2}):(\d{2})$/);
        if (!match) return { ok: false, timestamp: 0 };
        const hour = parseInt(match[1]);
        const minute = parseInt(match[2]);
        if (hour > 23 || minute > 59) return { ok: false, timestamp: 0 };

        if (root.customDate.length > 0) {
            const dateMatch = root.customDate.match(/^(\d{4})-(\d{2})-(\d{2})$/);
            if (!dateMatch) return { ok: false, timestamp: 0 };
            const date = new Date(parseInt(dateMatch[1]), parseInt(dateMatch[2]) - 1,
                parseInt(dateMatch[3]), hour, minute, 0, 0);
            return { ok: true, timestamp: date.getTime() };
        }

        const date = new Date();
        date.setHours(hour, minute, 0, 0);
        if (date.getTime() <= Date.now()) date.setDate(date.getDate() + 1);
        return { ok: true, timestamp: date.getTime() };
    }

    function saveForm() {
        const title = titleField.text.trim();
        if (title.length === 0) {
            root.formError = "Title is required";
            titleField.forceFocus();
            return;
        }
        const due = root.computeDue();
        if (!due.ok) {
            root.formError = "Use a valid time (HH:MM)";
            return;
        }
        const payload = {
            title: title,
            notes: notesField.text.trim(),
            dueTimestamp: due.timestamp,
            remindBeforeMinutes: 0
        };
        const saved = root.editingId === -1
            ? Tasks.add(payload)
            : Tasks.update(root.editingId, payload);
        if (!saved) {
            root.formError = "Could not save the task";
            return;
        }
        root.closeForm();
    }

    onFormOpenChanged: {
        if (root.formOpen) {
            modalExit.stop();
            root.modalActive = true;
            modalIntro.start();
        } else if (root.modalActive) {
            modalIntro.stop();
            modalExit.start();
        }
    }

    function scrollList(direction) {
        const limit = Math.max(0, taskList.contentHeight - taskList.height);
        taskList.contentY = Math.max(0, Math.min(limit, taskList.contentY + direction * 72));
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:tasks"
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
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 720)
        surfaceHeight: Math.min(parent.height - 100, 680)
        onCloseRequested: root.handleCloseRequest()
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Tasks"
                subtitle: `${Tasks.pendingCount} pending · ${Tasks.doneCount} done`
                icon: "checklist"
                iconPoints: 7 // M3E Cookie7Sided

                M3Button {
                    label: "New Task"
                    icon: "add"
                    variant: "filled"
                    buttonHeight: 40
                    iconSize: 18
                    labelSize: 12
                    enabled: !root.formOpen
                    onClicked: root.openNew()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close tasks"
                    onClicked: root.requestClose()
                }
            }

            M3SearchField {
                Layout.fillWidth: true
                placeholder: "Search tasks..."
                onTextChanged: root.query = text
                onDownPressed: root.scrollList(1)
                onUpPressed: root.scrollList(-1)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3SegmentedButton {
                    items: root.tabItems
                    currentIndex: root.tabIndex
                    onSelected: index => root.tabIndex = index
                }

                Item { Layout.fillWidth: true }

                M3Button {
                    visible: root.tabIndex === 1
                    label: "Clear completed"
                    icon: "delete_sweep"
                    variant: "text"
                    buttonHeight: 36
                    iconSize: 16
                    labelSize: 12
                    enabled: Tasks.doneCount > 0
                    onClicked: Tasks.clearDone()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: taskList
                    anchors.fill: parent
                    clip: true
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.visibleTasks
                    delegate: TaskCard {
                        width: ListView.view.width
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.visibleTasks.length === 0
                    spacing: 12

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 64
                        points: 7
                        icon: root.query.trim().length > 0
                            ? "search_off"
                            : root.tabIndex === 0 ? "task_alt" : "checklist"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? "No matches"
                            : root.tabIndex === 0 ? "No pending tasks" : "Nothing completed yet"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? `Nothing matches “${root.query.trim()}”`
                            : root.tabIndex === 0
                                ? "Add something to get started"
                                : "Finished tasks will show up here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Tasks.error.length > 0
                spacing: 6

                MaterialSymbol {
                    text: "error"
                    iconSize: 16
                    color: Appearance.m3colors.m3error
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tasks.error
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3error
                }
            }
        }

        Item {
            id: modalLayer
            anchors.fill: parent
            visible: root.modalActive
            z: 100

            Rectangle {
                anchors.fill: parent
                color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.closeForm()
                }
            }

            Rectangle {
                id: modalCard
                anchors.centerIn: parent
                width: Math.min(460, parent.width - 64)
                implicitHeight: modalContent.implicitHeight + 40
                height: implicitHeight
                radius: 28
                color: Appearance.m3colors.m3surfaceContainerHigh
                border.width: 1
                border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.25)
                opacity: 0
                scale: 0.95

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onClicked: {}
                }

                ColumnLayout {
                    id: modalContent
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 20
                    }
                    spacing: 12

                    StyledText {
                        text: root.editingId === -1 ? "New task" : "Edit task"
                        font.pixelSize: 18
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    M3TextField {
                        id: titleField
                        Layout.fillWidth: true
                        label: "Title"
                        placeholder: "What needs doing?"
                        maxLength: 60
                        showCounter: true
                        onAccepted: root.saveForm()
                    }

                    M3TextField {
                        id: notesField
                        Layout.fillWidth: true
                        label: "Notes"
                        placeholder: "Optional details"
                        maxLength: 120
                        onAccepted: root.saveForm()
                    }

                    StyledText {
                        text: "Reminder"
                        font.pixelSize: 11
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 8

                        M3FilterChip {
                            label: "No reminder"
                            selected: root.reminderMode === "none"
                            onClicked: root.selectReminder("none")
                        }
                        M3FilterChip {
                            label: "In 30m"
                            selected: root.reminderMode === "30m"
                            onClicked: root.selectReminder("30m")
                        }
                        M3FilterChip {
                            label: "In 1h"
                            selected: root.reminderMode === "1h"
                            onClicked: root.selectReminder("1h")
                        }
                        M3FilterChip {
                            label: "Today 18:00"
                            selected: root.reminderMode === "today"
                            onClicked: root.selectReminder("today")
                        }
                        M3FilterChip {
                            label: "Tomorrow 09:00"
                            selected: root.reminderMode === "tomorrow"
                            onClicked: root.selectReminder("tomorrow")
                        }
                        M3FilterChip {
                            label: "Custom"
                            selected: root.reminderMode === "custom"
                            onClicked: root.selectReminder("custom")
                        }
                    }

                    M3TextField {
                        id: customField
                        visible: root.reminderMode === "custom"
                        Layout.preferredWidth: 150
                        label: "Time"
                        placeholder: "HH:MM"
                        maxLength: 5
                        onTextChanged: root.customTime = text
                        onAccepted: root.saveForm()
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.formError.length > 0
                        spacing: 6

                        MaterialSymbol {
                            text: "error"
                            iconSize: 16
                            color: Appearance.m3colors.m3error
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.formError
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3error
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 12

                        M3Button {
                            label: "Cancel"
                            variant: "text"
                            buttonHeight: 40
                            onClicked: root.closeForm()
                        }

                        M3Button {
                            label: "Save"
                            icon: "check"
                            variant: "filled"
                            buttonHeight: 40
                            onClicked: root.saveForm()
                        }
                    }
                }
            }

            ParallelAnimation {
                id: modalIntro
                NumberAnimation {
                    target: modalCard
                    property: "opacity"
                    to: 1
                    duration: 180
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
                NumberAnimation {
                    target: modalCard
                    property: "scale"
                    to: 1
                    duration: 260
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.microBounce
                }
            }

            ParallelAnimation {
                id: modalExit
                NumberAnimation {
                    target: modalCard
                    property: "opacity"
                    to: 0
                    duration: 140
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
                NumberAnimation {
                    target: modalCard
                    property: "scale"
                    to: 0.95
                    duration: 160
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
                onFinished: root.modalActive = false
            }
        }
    }

    component TaskCard: M3Card {
        id: card
        required property var modelData

        readonly property bool overdue: root.isOverdue(card.modelData.dueTimestamp)
        readonly property bool soon: root.isSoon(card.modelData.dueTimestamp)
        readonly property bool alarm: !card.modelData.done && !card.modelData.notified
            && (card.overdue || card.soon)

        RowLayout {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            spacing: 8

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 20
                icon: card.modelData.done ? "check_circle" : "radio_button_unchecked"
                variant: card.modelData.done ? "tonal" : "standard"
                label: card.modelData.done ? "Mark as pending" : "Mark as done"
                onClicked: Tasks.toggle(card.modelData.id)
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                StyledText {
                    Layout.fillWidth: true
                    text: card.modelData.title
                    font.pixelSize: 14
                    font.weight: 600
                    font.strikeout: card.modelData.done
                    wrapMode: Text.Wrap
                    color: card.modelData.done
                        ? Appearance.m3colors.m3onSurfaceVariant
                        : Appearance.m3colors.m3onSurface
                    opacity: card.modelData.done ? 0.7 : 1
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: card.modelData.notes.length > 0
                    text: card.modelData.notes
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                Rectangle {
                    Layout.alignment: Qt.AlignLeft
                    visible: card.modelData.dueTimestamp > 0
                    implicitWidth: dueRow.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: card.modelData.done || card.modelData.notified
                        ? Appearance.m3colors.m3surfaceContainerHighest
                        : card.alarm
                            ? Appearance.m3colors.m3errorContainer
                            : Appearance.m3colors.m3secondaryContainer

                    Row {
                        id: dueRow
                        anchors.centerIn: parent
                        spacing: 4

                        MaterialSymbol {
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.modelData.notified ? "notifications_active" : "schedule"
                            iconSize: 13
                            color: card.modelData.done || card.modelData.notified
                                ? Appearance.m3colors.m3onSurfaceVariant
                                : card.alarm
                                    ? Appearance.m3colors.m3onErrorContainer
                                    : Appearance.m3colors.m3onSecondaryContainer
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.formatDue(card.modelData.dueTimestamp)
                            font.pixelSize: 10
                            font.weight: 600
                            color: card.modelData.done || card.modelData.notified
                                ? Appearance.m3colors.m3onSurfaceVariant
                                : card.alarm
                                    ? Appearance.m3colors.m3onErrorContainer
                                    : Appearance.m3colors.m3onSecondaryContainer
                        }
                    }
                }
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 32
                implicitHeight: 32
                iconSize: 18
                icon: "edit"
                label: "Edit task"
                onClicked: root.openEdit(card.modelData)
            }

            M3IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 32
                implicitHeight: 32
                iconSize: 20
                icon: "delete"
                label: "Delete task"
                onClicked: Tasks.remove(card.modelData.id)
            }
        }
    }
}

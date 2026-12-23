import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Task create/edit dialog. Owns the form fields and local validation; the
// panel owns the task store and applies the saved payload.
Item {
    id: root

    property bool opened: false
    property bool active: false
    property int editingId: -1

    property string reminderMode: "none"
    property string customTime: ""
    property string customDate: ""
    property string formError: ""

    signal saved(var payload)
    signal closed()

    visible: root.active
    z: 100

    onOpenedChanged: {
        if (root.opened) {
            root.active = true;
            modalIntro.start();
        } else if (root.active) {
            modalExit.start();
        }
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

    function openNew() {
        root.editingId = -1;
        titleField.text = "";
        notesField.text = "";
        root.reminderMode = "none";
        root.customTime = "";
        root.customDate = "";
        root.formError = "";
        customField.text = "";
        root.opened = true;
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
        root.opened = true;
        titleField.forceFocus();
    }

    function openAt(timestamp) {
        root.openNew();
        if (!timestamp) return;
        const preset = root.presetFor(timestamp);
        root.reminderMode = preset.mode;
        root.customTime = preset.time;
        root.customDate = preset.date;
        customField.text = preset.time;
    }

    function close() {
        if (!root.opened) return;
        root.opened = false;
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
        root.saved({
            id: root.editingId,
            title: title,
            notes: notesField.text.trim(),
            dueTimestamp: due.timestamp,
            remindBeforeMinutes: 0
        });
        root.close();
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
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
                    onClicked: root.close()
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
        onFinished: {
            root.active = false;
            root.closed();
        }
    }
}

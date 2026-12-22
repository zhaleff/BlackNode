pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Task store with due dates and reminders. The JSON file stays the source of
 * truth: FileView reads it, a debounced atomic write persists changes, and
 * malformed data is backed up instead of silently destroyed.
 */
Singleton {
    id: root

    readonly property string storageDir: `${Quickshell.env("XDG_DATA_HOME") || `${Directories.home}/.local/share`}/blacknode`
    readonly property string storagePath: `${root.storageDir}/tasks.json`
    readonly property int maxLength: 500
    readonly property int soonMinutes: 30

    property var tasks: []
    property string error: ""
    readonly property int pendingCount: root.tasks.filter(task => !task.done).length
    readonly property int doneCount: root.tasks.filter(task => task.done).length
    readonly property var pending: root.tasks.filter(task => !task.done)
    readonly property var completed: root.tasks
        .filter(task => task.done)
        .sort((a, b) => b.updatedAt - a.updatedAt)

    property int _nextId: 1
    property bool _loaded: false
    property bool _fileReady: false

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function _normalize(raw) {
        let parsed;
        try {
            parsed = JSON.parse(raw);
        } catch (error) {
            return { corrupt: true, tasks: [], nextId: 1 };
        }
        const list = Array.isArray(parsed) ? parsed : (Array.isArray(parsed?.tasks) ? parsed.tasks : []);
        const result = [];
        let nextId = 1;
        for (const item of list) {
            if (!item) continue;
            const title = String(item.title ?? item.text ?? "").trim();
            if (title.length === 0) continue;
            const id = Number.isFinite(Number(item.id)) ? Number(item.id) : nextId;
            nextId = Math.max(nextId, id + 1);
            const due = Number(item.dueTimestamp);
            result.push({
                id: id,
                title: title,
                notes: typeof item.notes === "string" ? item.notes : "",
                done: item.done === true,
                createdAt: Number(item.createdAt) || Date.now(),
                updatedAt: Number(item.updatedAt) || Number(item.createdAt) || Date.now(),
                dueTimestamp: Number.isFinite(due) && due > 0 ? due : 0,
                remindBeforeMinutes: Math.max(0, Math.min(1440, Number(item.remindBeforeMinutes) || 0)),
                notified: item.notified === true
            });
        }
        return { corrupt: false, tasks: result, nextId: nextId };
    }

    function _apply(raw) {
        const normalized = root._normalize(raw);
        root.tasks = normalized.tasks;
        root._nextId = normalized.nextId;
        if (normalized.corrupt) {
            root.error = "Saved tasks were unreadable; starting empty";
            backupProc.command = ["bash", "-c",
                `[ -f ${root.shellQuote(root.storagePath)} ]`
                + ` && cp ${root.shellQuote(root.storagePath)} ${root.shellQuote(root.storagePath + ".corrupt")} || true`];
            backupProc.running = true;
        }
        root._loaded = true;
        root.checkReminders();
    }

    function add(task) {
        const title = String(task.title ?? "").trim();
        if (title.length === 0) return false;
        const id = root._nextId;
        root._nextId = id + 1;
        const now = Date.now();
        root.tasks = [{
            id: id,
            title: title.slice(0, root.maxLength),
            notes: String(task.notes ?? "").slice(0, root.maxLength),
            done: false,
            createdAt: now,
            updatedAt: now,
            dueTimestamp: Number(task.dueTimestamp) || 0,
            remindBeforeMinutes: Math.max(0, Number(task.remindBeforeMinutes) || 0),
            notified: false
        }, ...root.tasks];
        return true;
    }

    function toggle(id) {
        root.tasks = root.tasks.map(task => {
            if (task.id !== id) return task;
            return {
                id: task.id,
                title: task.title,
                notes: task.notes,
                done: !task.done,
                createdAt: task.createdAt,
                updatedAt: Date.now(),
                dueTimestamp: task.dueTimestamp,
                remindBeforeMinutes: task.remindBeforeMinutes,
                notified: task.notified
            };
        });
    }

    function update(id, changes) {
        const title = String(changes.title ?? "").trim();
        if (title.length === 0) return false;
        const now = Date.now();
        root.tasks = root.tasks.map(task => {
            if (task.id !== id) return task;
            const dueTimestamp = Number(changes.dueTimestamp) || 0;
            const remindBeforeMinutes = Math.max(0, Number(changes.remindBeforeMinutes) || 0);
            const dueChanged = dueTimestamp !== task.dueTimestamp
                || remindBeforeMinutes !== task.remindBeforeMinutes;
            return {
                id: task.id,
                title: title.slice(0, root.maxLength),
                notes: String(changes.notes ?? "").slice(0, root.maxLength),
                done: task.done,
                createdAt: task.createdAt,
                updatedAt: now,
                dueTimestamp: dueTimestamp,
                remindBeforeMinutes: remindBeforeMinutes,
                notified: dueChanged ? false : task.notified
            };
        });
        return true;
    }

    function remove(id) {
        root.tasks = root.tasks.filter(task => task.id !== id);
    }

    function clearDone() {
        root.tasks = root.tasks.filter(task => !task.done);
    }

    function _notify(task) {
        const due = Qt.formatDateTime(new Date(task.dueTimestamp), "yyyy-MM-dd HH:mm");
        const body = task.notes.length > 0 ? `${task.notes} · Due ${due}` : `Due ${due}`;
        Quickshell.execDetached([
            "notify-send", "-a", "BlackNode Tasks", "-u", "critical",
            task.title, body
        ]);
    }

    function checkReminders() {
        const now = Date.now();
        const due = root.tasks.filter(task => {
            if (task.done || task.notified || task.dueTimestamp <= 0) return false;
            return now >= task.dueTimestamp - task.remindBeforeMinutes * 60000;
        });
        if (due.length === 0) return;
        for (const task of due) root._notify(task);
        root.tasks = root.tasks.map(task => {
            if (!due.some(item => item.id === task.id)) return task;
            return {
                id: task.id,
                title: task.title,
                notes: task.notes,
                done: task.done,
                createdAt: task.createdAt,
                updatedAt: now,
                dueTimestamp: task.dueTimestamp,
                remindBeforeMinutes: task.remindBeforeMinutes,
                notified: true
            };
        });
    }

    onTasksChanged: {
        if (root._loaded) saveTimer.restart();
    }

    Timer {
        id: saveTimer
        interval: 180
        onTriggered: root._save()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.checkReminders()
    }

    function _save() {
        if (saveProc.running) {
            saveTimer.restart();
            return;
        }
        const json = JSON.stringify(root.tasks);
        saveProc.command = ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && tmp=$(mktemp ${root.shellQuote(root.storageDir + "/.tasks.XXXXXX")})`
            + ` && printf '%s' ${root.shellQuote(json)} > "$tmp"`
            + ` && mv "$tmp" ${root.shellQuote(root.storagePath)}`];
        saveProc.running = true;
    }

    Component.onCompleted: prepareProc.running = true

    Process {
        id: prepareProc
        command: ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && [ -f ${root.shellQuote(root.storagePath)} ]`
            + ` || printf '[]' > ${root.shellQuote(root.storagePath)}`]
        onExited: root._fileReady = true
    }

    FileView {
        id: taskFile
        path: root._fileReady ? root.storagePath : ""
        onLoaded: root._apply(taskFile.text())
        onLoadFailed: error => {
            root._loaded = true;
        }
    }

    Process {
        id: saveProc
        onExited: (exitCode, exitStatus) => {
            root.error = exitCode === 0 ? "" : "Could not save tasks";
        }
    }

    Process {
        id: backupProc
    }
}

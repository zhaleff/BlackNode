pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string storageDir: `${Quickshell.env("XDG_DATA_HOME") || `${Directories.home}/.local/share`}/blacknode`
    readonly property string storagePath: `${root.storageDir}/bookmarks.json`
    readonly property int maxItems: 200

    property var items: []
    property string error: ""
    property bool ready: false
    property bool loaded: false
    property bool applyingFile: false

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function validUrl(value) {
        return /^https?:\/\/[^\s/]+(?:\/[^\s]*)?$/i.test(String(value ?? "").trim());
    }

    function titleFromUrl(value) {
        const match = String(value).trim().match(/^https?:\/\/([^/:?#]+)/i);
        return match ? match[1].replace(/^www\./i, "") : String(value).trim();
    }

    function normalize(raw) {
        let parsed;
        try {
            parsed = JSON.parse(raw);
        } catch (error) {
            return { corrupt: true, items: [] };
        }
        const list = Array.isArray(parsed) ? parsed : (Array.isArray(parsed?.items) ? parsed.items : []);
        const result = [];
        const seen = new Set();
        for (const value of list) {
            if (!value) continue;
            const url = String(value.url ?? "").trim();
            if (!root.validUrl(url) || seen.has(url)) continue;
            seen.add(url);
            result.push({
                title: String(value.title ?? "").trim().slice(0, 80) || root.titleFromUrl(url),
                url,
                createdAt: Number(value.createdAt) || Date.now()
            });
            if (result.length >= root.maxItems) break;
        }
        return { corrupt: false, items: result };
    }

    function add(title, url) {
        const cleanUrl = String(url ?? "").trim();
        if (!root.validUrl(cleanUrl) || root.items.some(item => item.url === cleanUrl)) return false;
        root.items = [{
            title: String(title ?? "").trim().slice(0, 80) || root.titleFromUrl(cleanUrl),
            url: cleanUrl,
            createdAt: Date.now()
        }, ...root.items].slice(0, root.maxItems);
        return true;
    }

    function remove(url) {
        const before = root.items.length;
        root.items = root.items.filter(item => item.url !== String(url));
        return before !== root.items.length;
    }

    function open(url) {
        if (root.validUrl(url)) Quickshell.execDetached(["xdg-open", String(url)]);
    }

    function save() {
        if (saveProc.running) {
            saveTimer.restart();
            return;
        }
        const json = JSON.stringify({ items: root.items });
        saveProc.command = ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && tmp=$(mktemp ${root.shellQuote(root.storageDir + "/.bookmarks.XXXXXX")})`
            + ` && printf '%s' ${root.shellQuote(json)} > "$tmp"`
            + ` && mv "$tmp" ${root.shellQuote(root.storagePath)}`];
        saveProc.running = true;
    }

    onItemsChanged: {
        if (root.loaded && !root.applyingFile) saveTimer.restart();
    }

    Timer {
        id: saveTimer
        interval: 180
        onTriggered: root.save()
    }

    Component.onCompleted: prepareProc.running = true

    Process {
        id: prepareProc
        command: ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.storageDir)}`
            + ` && { [ -f ${root.shellQuote(root.storagePath)} ]`
            + ` || printf '{"items":[]}' > ${root.shellQuote(root.storagePath)}; }`]
        onExited: exitCode => root.ready = exitCode === 0
    }

    FileView {
        id: bookmarkFile
        path: root.ready ? root.storagePath : ""
        watchChanges: true
        onLoaded: {
            const normalized = root.normalize(bookmarkFile.text());
            root.applyingFile = true;
            root.items = normalized.items;
            root.applyingFile = false;
            root.error = normalized.corrupt ? "Saved bookmarks were unreadable" : "";
            root.loaded = true;
            if (normalized.corrupt) backupProc.running = true;
        }
        onLoadFailed: {
            root.loaded = true;
            root.error = "Could not load bookmarks";
        }
    }

    Process {
        id: saveProc
        onExited: (exitCode, exitStatus) => {
            root.error = exitCode === 0 ? "" : "Could not save bookmarks";
        }
    }

    Process {
        id: backupProc
        command: ["bash", "-c",
            `[ -f ${root.shellQuote(root.storagePath)} ]`
            + ` && cp ${root.shellQuote(root.storagePath)} ${root.shellQuote(root.storagePath + ".corrupt")}`
            + ` || true`]
    }
}

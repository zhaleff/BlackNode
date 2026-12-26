pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * cliphist backend. Keeps the native tools (cliphist + wl-copy); this only
 * parses entries and exposes copy / pin / delete / wipe.
 */
Singleton {
    id: root

    readonly property string pinsDir: `${Directories.home}/.local/share/cliphist/pins`
    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || `${Directories.home}/.cache`}/blacknode/cliphist`

    property var entries: []
    property var pins: []
    property string decodedText: ""
    property int decodedId: -1
    property string decodedPath: ""
    property int _pendingId: -1

    signal refreshed()

    readonly property string pinsCommand: {
        const dir = root.shellQuote(root.pinsDir);
        return `mkdir -p ${dir}; for f in ${dir}/*; do`
            + ` [ -e "$f" ] || continue;`
            + ` mime=$(file -b --mime-type "$f");`
            + ` if [[ $mime == image/* ]]; then printf '%s\\t%s\\t\\n' "$f" "$mime";`
            + ` else printf '%s\\t%s\\t%s\\n' "$f" "$mime" "$(head -c 120 "$f" | tr '\\n\\t' '  ')"; fi;`
            + ` done`;
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function entryId(entry) {
        const match = String(entry).match(/^(\d+)\t/);
        return match ? parseInt(match[1]) : 0;
    }

    function entryIsImage(entry) {
        return /^\d+\t\[\[ binary data .*\d+x\d+.*\]\]$/.test(String(entry));
    }

    function entryText(entry) {
        const raw = String(entry);
        const tab = raw.indexOf("\t");
        return tab < 0 ? raw : raw.slice(tab + 1);
    }

    function entryDimensions(entry) {
        const match = String(entry).match(/(\d+)x(\d+)/);
        return match ? [parseInt(match[1]), parseInt(match[2])] : [0, 0];
    }

    function imageCachePath(entry) {
        return `${root.cacheDir}/${root.entryId(entry)}`;
    }

    function refresh() {
        if (!listProc.running) listProc.running = true;
        if (!pinsProc.running) pinsProc.running = true;
    }

    function refreshPins() {
        if (!pinsProc.running) pinsProc.running = true;
    }

    function decodeText(entry) {
        root._pendingId = root.entryId(entry);
        root.decodedId = -1;
        root.decodedPath = "";
        root.decodedText = "";
        decodeProc.command = ["bash", "-c", `cliphist decode ${root._pendingId}`];
        decodeProc.running = true;
    }

    // Pins are plain files, not cliphist ids, so they need their own read.
    function decodePin(pin) {
        root._pendingId = -1;
        root.decodedId = -1;
        root.decodedPath = pin.path;
        root.decodedText = "";
        decodeProc.command = ["bash", "-c", `head -c 200000 ${root.shellQuote(pin.path)}`];
        decodeProc.running = true;
    }

    function copy(entry) {
        Quickshell.execDetached(["bash", "-c", `cliphist decode ${root.entryId(entry)} | wl-copy`]);
    }

    function copyPin(pin) {
        const path = root.shellQuote(pin.path);
        const mime = String(pin.mime ?? "");
        if (mime.startsWith("image/")) {
            Quickshell.execDetached(["bash", "-c", `wl-copy --type ${root.shellQuote(mime)} < ${path}`]);
            return;
        }
        Quickshell.execDetached(["bash", "-c", `wl-copy < ${path}`]);
    }

    function isPinned(entry) {
        const prefix = `pin_${root.entryId(entry)}_`;
        for (const pin of root.pins) {
            if (pin.path.split("/").pop().startsWith(prefix)) return true;
        }
        return false;
    }

    function pin(entry) {
        const id = root.entryId(entry);
        if (root.isPinned(entry)) {
            unpinProc.command = ["bash", "-c",
                `rm -f ${root.shellQuote(root.pinsDir)}/pin_${id}_*`];
            unpinProc.running = true;
            return;
        }
        pinProc.command = ["bash", "-c",
            `mkdir -p ${root.shellQuote(root.pinsDir)}`
            + ` && cliphist decode ${id} > ${root.shellQuote(root.pinsDir + `/pin_${id}_`)}$(date +%s%N)`];
        pinProc.running = true;
    }

    function deleteEntry(entry) {
        deleteProc.command = ["bash", "-c",
            `printf '%s' ${root.shellQuote(entry)} | cliphist delete`
            + `; rm -f ${root.shellQuote(root.imageCachePath(entry))}`];
        deleteProc.running = true;
    }

    function unpin(pin) {
        unpinProc.command = ["rm", "-f", pin.path];
        unpinProc.running = true;
    }

    function wipe() {
        wipeProc.running = true;
    }

    Process {
        id: decodeProc
        stdout: StdioCollector {
            id: decodeOutput
        }
        onExited: {
            root.decodedText = decodeOutput.text;
            root.decodedId = root._pendingId;
        }
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        property var buffer: []

        stdout: SplitParser {
            onRead: line => listProc.buffer.push(line)
        }
        onRunningChanged: {
            if (running) listProc.buffer = [];
        }
        onExited: {
            root.entries = listProc.buffer;
            if (!pinsProc.running) root.refreshed();
        }
    }

    Process {
        id: pinsProc
        property var buffer: []

        command: ["bash", "-c", root.pinsCommand]
        stdout: SplitParser {
            onRead: line => {
                const [path, mime, preview] = line.split("\t");
                pinsProc.buffer.push({
                    path: path,
                    mime: mime ?? "",
                    preview: preview ?? ""
                });
            }
        }
        onRunningChanged: {
            if (running) pinsProc.buffer = [];
        }
        onExited: {
            root.pins = pinsProc.buffer;
            if (!listProc.running) root.refreshed();
        }
    }

    Process {
        id: pinProc
        onExited: root.refreshPins()
    }

    Process {
        id: deleteProc
        onExited: root.refresh()
    }

    Process {
        id: unpinProc
        onExited: root.refreshPins()
    }

    Process {
        id: wipeProc
        command: ["cliphist", "wipe"]
        onExited: {
            Quickshell.execDetached(["rm", "-rf", root.cacheDir]);
            root.refresh();
        }
    }
}

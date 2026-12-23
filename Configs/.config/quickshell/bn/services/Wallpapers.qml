pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

/**
 * Wallpaper directory browser. The existing matugen/awww script remains the
 * single apply path; this only lists images and invokes it.
 */
Singleton {
    id: root

    readonly property var extensions: ["jpg", "jpeg", "png", "webp", "avif", "bmp", "gif"]
    readonly property string pictures: `${Directories.home}/Pictures`
    readonly property string downloads: `${Directories.home}/Downloads`
    readonly property string applyScript: `${Directories.home}/.local/bin/blacknode/wallpaper-apply.sh`
    readonly property var filtered: {
        const needle = root.searchQuery.trim().toLowerCase();
        if (needle.length === 0) return root.entries;
        return root.entries.filter(entry => entry.name.toLowerCase().includes(needle));
    }

    property string directory: `${root.pictures}/Wallpapers`
    property string searchQuery: ""
    property bool darkMode: Appearance.m3colors.darkmode
    property var entries: []

    function reload() {
        const list = [];
        for (let i = 0; i < folderModel.count; i++) {
            let path = String(folderModel.get(i, "filePath") ?? "");
            if (path.startsWith("file://")) {
                try {
                    path = decodeURIComponent(path.slice(7));
                } catch (error) {}
            }
            if (path.length === 0) continue;
            list.push({
                path: path,
                name: String(folderModel.get(i, "fileName") ?? path.split("/").pop()),
                isDir: folderModel.get(i, "fileIsDir") === true
            });
        }
        list.sort((a, b) => a.isDir === b.isDir
            ? a.name.localeCompare(b.name)
            : (a.isDir ? -1 : 1));
        root.entries = list;
    }

    function setDirectory(path) {
        root.entries = [];
        root.directory = path;
        reloadTimer.restart();
    }

    function navigateUp() {
        const trimmed = root.directory.replace(/\/+$/, "");
        const slash = trimmed.lastIndexOf("/");
        if (slash > 0) root.setDirectory(trimmed.slice(0, slash));
    }

    function apply(path) {
        if (!path || path.length === 0) return;
        applyProc.command = ["bash", root.applyScript, path, root.darkMode ? "dark" : "light"];
        applyProc.running = true;
    }

    function random() {
        const images = root.filtered.filter(entry => !entry.isDir);
        if (images.length === 0) return;
        root.apply(images[Math.floor(Math.random() * images.length)].path);
    }

    onDirectoryChanged: reloadTimer.restart()

    Timer {
        id: reloadTimer
        interval: 40
        onTriggered: root.reload()
    }

    FolderListModel {
        id: folderModel
        folder: Qt.resolvedUrl(root.directory + "/")
        nameFilters: root.extensions.map(extension => `*.${extension}`)
        showDirs: true
        showOnlyReadable: true
        sortField: FolderListModel.Name
        onCountChanged: reloadTimer.restart()
        onFolderChanged: reloadTimer.restart()
    }

    Process {
        id: applyProc
    }
}

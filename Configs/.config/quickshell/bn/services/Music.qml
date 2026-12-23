pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Io

/**
 * Active MPRIS player plus the small amount of derived state the panel needs.
 * Lyrics come from a local .lrc when available, then from a short provider
 * chain. Text is parsed once per track and only the current window is rendered.
 */
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = root.players;
        for (const item of list) {
            if (item.isPlaying) return item;
        }
        return list.length > 0 ? list[0] : null;
    }

    readonly property bool available: root.player !== null
    readonly property string identity: root.player?.identity ?? ""
    readonly property string title: root.player?.trackTitle ?? ""
    readonly property string artist: root.player?.trackArtist ?? ""
    readonly property string album: root.player?.trackAlbum ?? ""
    readonly property string artUrl: root.player?.trackArtUrl ?? ""
    readonly property real length: root.player?.length ?? 0
    readonly property bool isPlaying: root.player?.isPlaying ?? false
    readonly property bool canSeek: root.player?.canSeek ?? false
    readonly property bool shuffle: root.player?.shuffle ?? false
    readonly property int loopState: root.player?.loopState ?? MprisLoopState.None
    readonly property bool looping: root.loopState !== MprisLoopState.None
    readonly property bool loopTrack: root.loopState === MprisLoopState.Track
    readonly property real volume: root.player?.volume ?? 0

    property real elapsed: 0
    readonly property real progress: root.length > 0
        ? Math.max(0, Math.min(1, root.elapsed / root.length))
        : 0

    property bool active: false
    property var lyrics: []
    property int lyricIndex: -1
    property bool lyricsSynced: false
    property string lyricsState: "idle"
    readonly property string currentLyric: {
        const line = root.lyrics?.[root.lyricIndex];
        return line ? line.text : "";
    }
    readonly property string previousLyric: {
        const line = root.lyrics?.[root.lyricIndex - 1];
        return line ? line.text : "";
    }
    readonly property string nextLyric: {
        const line = root.lyrics?.[root.lyricIndex + 1];
        return line ? line.text : "";
    }

    property real _lastVolume: 0.5
    property string _trackKey: ""
    property string _trackBase: ""
    property int _providerIndex: 0
    property int _requestToken: 0

    readonly property var lyricProviders: [
        {
            name: "LRCLIB",
            kind: "lrclib",
            url: (artist, title) => `https://lrclib.net/api/get?artist_name=${encodeURIComponent(artist)}&track_name=${encodeURIComponent(title)}`
        },
        {
            name: "LRCLIB search",
            kind: "lrclib-search",
            url: (artist, title) => `https://lrclib.net/api/search?q=${encodeURIComponent(`${artist} ${title}`)}`
        },
        {
            name: "lyrics.ovh",
            kind: "json",
            url: (artist, title) => `https://api.lyrics.ovh/v1/${encodeURIComponent(artist)}/${encodeURIComponent(title)}`
        },
        {
            name: "PopCat",
            kind: "json",
            url: (artist, title) => `https://api.popcat.xyz/lyrics?song=${encodeURIComponent(title)}`
        },
        {
            name: "Lyrist",
            kind: "json",
            url: (artist, title) => `https://lyrist.vercel.app/api/${encodeURIComponent(title)}/${encodeURIComponent(artist)}`
        }
    ]

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function _filePath(url) {
        let value = String(url ?? "");
        if (value.startsWith("file://")) value = value.slice(7);
        else if (value.length === 0 || value.includes("://")) return "";
        try {
            value = decodeURIComponent(value);
        } catch (error) {}
        return value;
    }

    function _trackBaseFromPlayer() {
        const metadata = root.player?.metadata ?? {};
        const path = root._filePath(metadata["xesam:url"] ?? "");
        if (path.length === 0) return "";
        const slash = path.lastIndexOf("/");
        const dot = path.lastIndexOf(".");
        return dot > slash ? path.slice(0, dot) : path;
    }

    function _safeName(value) {
        return String(value ?? "").replace(/[\\/:*?"<>|]/g, "_").trim();
    }

    function _loadLyrics() {
        root.lyrics = [];
        root.lyricIndex = -1;
        root.lyricsSynced = false;
        root._providerIndex = 0;
        root._requestToken++;
        root._trackBase = root._trackBaseFromPlayer();
        if (root.title.length === 0 && root._trackBase.length === 0) {
            root.lyricsState = "none";
            return;
        }

        const fallback = `${Quickshell.env("XDG_DATA_HOME") || `${Directories.home}/.local/share`}`
            + `/blacknode/lyrics/${root._safeName(root.artist)} - ${root._safeName(root.title)}.lrc`;
        const candidates = [];
        if (root._trackBase.length > 0) candidates.push(`${root._trackBase}.lrc`);
        candidates.push(fallback);

        root.lyricsState = "loading";
        localProc.token = root._requestToken;
        localProc.command = ["bash", "-c",
            `for f in ${candidates.map(root.shellQuote).join(" ")}; do`
            + ` [ -f "$f" ] && { cat "$f"; exit 0; }; done; exit 1`];
        localProc.running = true;
    }

    function _fetchNextProvider() {
        if (root._providerIndex >= root.lyricProviders.length) {
            root.lyricsState = "none";
            return;
        }
        const index = root._providerIndex++;
        const provider = root.lyricProviders[index];
        onlineProc.provider = provider;
        onlineProc.token = root._requestToken;
        onlineProc.command = ["bash", "-c",
            `curl -fsSL --max-time 8 ${root.shellQuote(provider.url(root.artist, root.title))}`];
        onlineProc.running = true;
    }

    function _extractLyrics(provider, raw) {
        let json;
        try {
            json = JSON.parse(raw);
        } catch (error) {
            return "";
        }
        if (provider.kind === "lrclib")
            return json.syncedLyrics || json.plainLyrics || "";
        if (provider.kind === "lrclib-search") {
            if (!Array.isArray(json)) return "";
            for (const item of json) {
                const text = item.syncedLyrics || item.plainLyrics || "";
                if (text.length > 0) return text;
            }
            return "";
        }
        return typeof json.lyrics === "string" ? json.lyrics : "";
    }

    function _parseLyrics(raw) {
        const body = String(raw ?? "");
        const hasTimestamps = /\[\d+:\d+/.test(body);

        if (!hasTimestamps) {
            root.lyrics = body.split("\n")
                .map(line => line.trim())
                .filter(line => line.length > 0)
                .map(line => ({ time: -1, text: line }));
            root.lyricsSynced = false;
            root.lyricIndex = -1;
            root.lyricsState = root.lyrics.length > 0 ? "ready" : "none";
            return;
        }

        const parsed = [];
        for (const row of body.split("\n")) {
            const text = row.replace(/\[[^\]]*\]/g, "").trim();
            if (text.length === 0) continue;
            const stamp = /\[(\d+):(\d+)(?:[.:](\d+))?\]/g;
            let match;
            while ((match = stamp.exec(row)) !== null) {
                const fraction = match[3] ? parseInt(match[3]) / Math.pow(10, match[3].length) : 0;
                parsed.push({
                    time: parseInt(match[1]) * 60 + parseInt(match[2]) + fraction,
                    text: text
                });
            }
        }
        parsed.sort((a, b) => a.time - b.time);
        root.lyrics = parsed;
        root.lyricsSynced = true;
        root.lyricsState = parsed.length > 0 ? "ready" : "none";
        root._syncLyricIndex();
    }

    function _syncLyricIndex() {
        if (!root.lyricsSynced) {
            root.lyricIndex = -1;
            return;
        }
        const lines = root.lyrics;
        if (lines.length === 0) {
            root.lyricIndex = -1;
            return;
        }
        // Intro or a seek before the first line: nothing is being sung yet.
        if (root.elapsed < lines[0].time) {
            root.lyricIndex = -1;
            return;
        }
        let index = Math.max(0, root.lyricIndex);
        while (index + 1 < lines.length && lines[index + 1].time <= root.elapsed) index++;
        while (index > 0 && lines[index].time > root.elapsed) index--;
        root.lyricIndex = index;
    }

    function _resetTrack() {
        if (!root.active) return;
        const key = `${root.title}|${root.artist}|${root.album}`;
        if (key === root._trackKey) return;
        root._trackKey = key;
        root.elapsed = root.player?.position ?? 0;
        root._loadLyrics();
    }

    function playPause() {
        root.player?.togglePlaying();
    }

    function next() {
        root.player?.next();
    }

    function previous() {
        root.player?.previous();
    }

    function seekTo(fraction) {
        if (!root.player?.canSeek || root.length <= 0) return;
        root.player.position = Math.max(0, Math.min(1, fraction)) * root.length;
        root.elapsed = root.player.position;
    }

    function seekToTime(seconds) {
        if (root.length > 0) root.seekTo(seconds / root.length);
    }

    function seekByTime(seconds) {
        root.seekToTime(root.elapsed + seconds);
    }

    function changeVolume(delta) {
        if (!root.player) return;
        const next = Math.max(0, Math.min(1, root.player.volume + delta));
        if (next > 0) root._lastVolume = next;
        root.player.volume = next;
    }

    function toggleMute() {
        if (!root.player) return;
        if (root.player.volume > 0) {
            root._lastVolume = root.player.volume;
            root.player.volume = 0;
        } else {
            root.player.volume = root._lastVolume > 0 ? root._lastVolume : 0.5;
        }
    }

    function toggleShuffle() {
        if (root.player) root.player.shuffle = !root.player.shuffle;
    }

    function cycleLoop() {
        if (!root.player) return;
        const current = root.player.loopState;
        root.player.loopState = current === MprisLoopState.None
            ? MprisLoopState.Playlist
            : current === MprisLoopState.Playlist
                ? MprisLoopState.Track
                : MprisLoopState.None;
    }

    onPlayerChanged: root._resetTrack()
    onTitleChanged: root._resetTrack()
    onActiveChanged: {
        if (root.active) {
            root._trackKey = "";
            root._resetTrack();
        } else {
            root._requestToken++;
            localProc.running = false;
            onlineProc.running = false;
            root.lyricIndex = -1;
            root.lyrics = [];
            root.lyricsSynced = false;
            root.lyricsState = "idle";
        }
    }
    onElapsedChanged: if (root.active) root._syncLyricIndex()

    Connections {
        target: root.player

        function onPositionChanged() {
            if (!root.player) return;
            root.elapsed = root.player.position;
        }

        function onIsPlayingChanged() {
            if (!root.player) return;
            if (!root.player.isPlaying) root.elapsed = root.player.position;
        }
    }

    Timer {
        interval: 250
        running: root.active
        repeat: true
        onTriggered: {
            if (!root.player) return;
            if (root.player.isPlaying) root.elapsed = Math.min(root.length, root.elapsed + 0.25);
            else root.elapsed = root.player.position;
        }
    }

    Process {
        id: localProc
        property int token: 0

        stdout: StdioCollector {
            onStreamFinished: {
                if (localProc.token !== root._requestToken) return;
                if (text.trim().length > 0) root._parseLyrics(text);
                else root._fetchNextProvider();
            }
        }
    }

    Process {
        id: onlineProc
        property int token: 0
        property var provider: null

        stdout: StdioCollector {
            id: onlineOutput
        }

        onExited: (exitCode, exitStatus) => {
            if (onlineProc.token !== root._requestToken) return;
            if (exitCode === 0) {
                const text = root._extractLyrics(onlineProc.provider, onlineOutput.text);
                if (text.trim().length > 0) {
                    root._parseLyrics(text);
                    return;
                }
            }
            root._fetchNextProvider();
        }
    }
}

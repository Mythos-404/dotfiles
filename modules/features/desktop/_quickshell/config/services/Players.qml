pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.core

Singleton {
    id: root

    readonly property var list: Mpris.players.values
    readonly property var active: {
        const manual = props.manualActive;
        if (manual && (manual.isPlaying || !list.some(player => player.isPlaying)))
            return manual;
        return list.find(player => player.isPlaying) ?? manual ?? list[0] ?? null;
    }
    readonly property bool available: active !== null
    readonly property string title: active?.trackTitle ?? ""
    readonly property string artist: active?.trackArtist ?? ""
    readonly property string album: active?.trackAlbum ?? ""
    readonly property string artUrl: active?.trackArtUrl ?? ""
    readonly property bool playing: active?.isPlaying ?? false
    readonly property real position: active?.position ?? 0
    readonly property real length: active?.length ?? 0
    readonly property bool canPlay: active?.canPlay ?? false
    readonly property bool canPause: active?.canPause ?? false
    readonly property bool canTogglePlaying: active?.canTogglePlaying ?? false
    readonly property bool canGoNext: active?.canGoNext ?? false
    readonly property bool canGoPrevious: active?.canGoPrevious ?? false
    readonly property bool canSeek: active?.canSeek ?? false
    property bool monitorPosition: false

    function setActive(player: var): void {
        props.manualActive = player;
    }

    function clearActive(): void {
        props.manualActive = null;
    }

    function togglePlaying(): bool {
        if (!active?.canTogglePlaying)
            return false;
        active.togglePlaying();
        return true;
    }

    function play(): bool {
        if (!active?.canPlay)
            return false;
        active.play();
        return true;
    }

    function pause(): bool {
        if (!active?.canPause)
            return false;
        active.pause();
        return true;
    }

    function next(): bool {
        if (!active?.canGoNext)
            return false;
        active.next();
        return true;
    }

    function previous(): bool {
        if (!active?.canGoPrevious)
            return false;
        active.previous();
        return true;
    }

    function stop(): bool {
        if (!active)
            return false;
        active.stop();
        return true;
    }

    function seek(seconds: real): bool {
        if (!active?.canSeek || !active.positionSupported || !active.lengthSupported || !Number.isFinite(seconds))
            return false;
        active.position = Math.max(0, Math.min(length, seconds));
        return true;
    }

    PersistentProperties {
        id: props

        property MprisPlayer manualActive
        reloadableId: "players"
    }

    Timer {
        interval: 1000
        running: root.monitorPosition && root.playing && (root.active?.positionSupported ?? false)
        repeat: true
        onTriggered: root.active.positionChanged()
    }

    IpcHandler {
        target: "mpris"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                playing: root.playing,
                title: root.title,
                artist: root.artist,
                album: root.album,
                position: root.position,
                length: root.length,
                canPlay: root.canPlay,
                canPause: root.canPause,
                canTogglePlaying: root.canTogglePlaying,
                canGoNext: root.canGoNext,
                canGoPrevious: root.canGoPrevious,
                canSeek: root.canSeek
            });
        }

        function list(): string {
            return JSON.stringify(root.list.map(player => ({
                    name: player.identity,
                    dbusName: player.dbusName,
                    playing: player.isPlaying,
                    title: player.trackTitle,
                    artist: player.trackArtist
                })));
        }

        function get(propertyName: string): string {
            if (!root.active)
                return "";
            const value = root.active[propertyName];
            return value === undefined || value === null ? "" : String(value);
        }

        function play(): bool {
            return root.play();
        }

        function pause(): bool {
            return root.pause();
        }

        function playPause(): bool {
            return root.togglePlaying();
        }

        function next(): bool {
            return root.next();
        }

        function previous(): bool {
            return root.previous();
        }

        function stop(): bool {
            return root.stop();
        }

        function seek(seconds: real): bool {
            return root.seek(seconds);
        }

        function setActive(index: int): bool {
            const player = root.list[index];
            if (!player)
                return false;
            root.setActive(player);
            return true;
        }

        function setActiveByName(name: string): bool {
            const player = root.list.find(item => item.identity === name || item.dbusName === name);
            if (!player)
                return false;
            root.setActive(player);
            return true;
        }

        function clearActive(): void {
            root.clearActive();
        }
    }
}

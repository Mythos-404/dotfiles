pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    id: root

    property list<var> sinks: []
    property list<var> sources: []
    property list<var> streams: []

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool available: Pipewire.ready
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real sourceVolume: source?.audio?.volume ?? 0
    readonly property bool sourceMuted: source?.audio?.muted ?? false

    function refreshNodes(): void {
        const newSinks = [];
        const newSources = [];
        const newStreams = [];

        for (const node of Pipewire.nodes.values) {
            if (!node.isStream) {
                if (node.isSink)
                    newSinks.push(node);
                else if (node.audio)
                    newSources.push(node);
            } else if (node.audio) {
                newStreams.push(node);
            }
        }

        sinks = newSinks;
        sources = newSources;
        streams = newStreams;
    }

    function setVolume(value: real): bool {
        if (!sink?.ready || !sink.audio || !Number.isFinite(value))
            return false;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, value));
        return true;
    }

    function incrementVolume(amount: real): bool {
        return setVolume(volume + (Number.isFinite(amount) ? amount : 0.05));
    }

    function decrementVolume(amount: real): bool {
        return setVolume(volume - (Number.isFinite(amount) ? amount : 0.05));
    }

    function setMuted(value: bool): bool {
        if (!sink?.ready || !sink.audio)
            return false;
        sink.audio.muted = value;
        return true;
    }

    function setSourceVolume(value: real): bool {
        if (!source?.ready || !source.audio || !Number.isFinite(value))
            return false;
        source.audio.muted = false;
        source.audio.volume = Math.max(0, Math.min(1, value));
        return true;
    }

    function incrementSourceVolume(amount: real): bool {
        return setSourceVolume(sourceVolume + (Number.isFinite(amount) ? amount : 0.05));
    }

    function decrementSourceVolume(amount: real): bool {
        return setSourceVolume(sourceVolume - (Number.isFinite(amount) ? amount : 0.05));
    }

    function setSourceMuted(value: bool): bool {
        if (!source?.ready || !source.audio)
            return false;
        source.audio.muted = value;
        return true;
    }

    function setDefaultSink(node: var): bool {
        if (!sinks.includes(node))
            return false;
        Pipewire.preferredDefaultAudioSink = node;
        return true;
    }

    function setDefaultSource(node: var): bool {
        if (!sources.includes(node))
            return false;
        Pipewire.preferredDefaultAudioSource = node;
        return true;
    }

    function cycleSink(): bool {
        if (sinks.length === 0)
            return false;
        const index = sinks.findIndex(node => node === sink);
        return setDefaultSink(sinks[(index + 1) % sinks.length]);
    }

    function setStreamVolume(stream: var, value: real): bool {
        if (!stream?.ready || !stream.audio || !Number.isFinite(value))
            return false;
        stream.audio.muted = false;
        stream.audio.volume = Math.max(0, Math.min(1, value));
        return true;
    }

    function setStreamMuted(stream: var, value: bool): bool {
        if (!stream?.ready || !stream.audio)
            return false;
        stream.audio.muted = value;
        return true;
    }

    function getStreamName(stream: var): string {
        return stream?.properties["application.name"] || stream?.description || stream?.name || "";
    }

    Component.onCompleted: refreshNodes()

    Connections {
        target: Pipewire.nodes

        function onValuesChanged() {
            root.refreshNodes();
        }
    }

    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.sinks, root.sources, root.streams).filter(node => node)
    }

    IpcHandler {
        target: "audio"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                volume: root.volume,
                muted: root.muted,
                sourceVolume: root.sourceVolume,
                sourceMuted: root.sourceMuted,
                sink: root.sink?.description ?? "",
                source: root.source?.description ?? ""
            });
        }

        function list(): string {
            const describe = (node, isDefault) => ({
                    id: node.id,
                    name: node.name,
                    description: node.description,
                    default: isDefault
                });
            return JSON.stringify({
                sinks: root.sinks.map(node => describe(node, node === root.sink)),
                sources: root.sources.map(node => describe(node, node === root.source)),
                streams: root.streams.map(node => ({
                    id: node.id,
                    name: root.getStreamName(node),
                    volume: node.audio?.volume ?? 0,
                    muted: node.audio?.muted ?? false
                }))
            });
        }

        function setVolume(value: real): bool {
            return root.setVolume(value);
        }

        function increment(amount: real): bool {
            return root.incrementVolume(amount);
        }

        function decrement(amount: real): bool {
            return root.decrementVolume(amount);
        }

        function setMuted(value: bool): bool {
            return root.setMuted(value);
        }

        function setSourceVolume(value: real): bool {
            return root.setSourceVolume(value);
        }

        function incrementSource(amount: real): bool {
            return root.incrementSourceVolume(amount);
        }

        function decrementSource(amount: real): bool {
            return root.decrementSourceVolume(amount);
        }

        function setSourceMuted(value: bool): bool {
            return root.setSourceMuted(value);
        }

        function setDefaultSink(id: int): bool {
            const node = root.sinks.find(item => item.id === id);
            return node ? root.setDefaultSink(node) : false;
        }

        function setDefaultSource(id: int): bool {
            const node = root.sources.find(item => item.id === id);
            return node ? root.setDefaultSource(node) : false;
        }

        function cycleSink(): bool {
            return root.cycleSink();
        }
    }
}

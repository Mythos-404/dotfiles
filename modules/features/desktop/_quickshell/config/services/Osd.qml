pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool available: true
    property string kind: ""
    property real value: 0
    property bool muted: false
    property bool visible: false
    property bool audioInitialized: false
    property bool microphoneInitialized: false
    property bool brightnessInitialized: false

    signal requested(string kind, real value, bool muted)

    function show(kind: string, value: real, muted: bool): void {
        root.kind = kind;
        root.value = value;
        root.muted = muted;
        visible = true;
        requested(kind, value, muted);
        deadline.restart();
    }

    function audioChanged(): void {
        if (audioInitialized && Audio.sink?.ready)
            show("volume", Audio.volume, Audio.muted);
        audioInitialized = Audio.sink?.ready ?? false;
    }

    function microphoneChanged(): void {
        if (microphoneInitialized && Audio.source?.ready)
            show("microphone", Audio.sourceVolume, Audio.sourceMuted);
        microphoneInitialized = Audio.source?.ready ?? false;
    }

    function initialize(): void {
        audioInitialized = Audio.sink?.ready ?? false;
        microphoneInitialized = Audio.source?.ready ?? false;
        brightnessInitialized = Brightness.available;
    }

    Connections {
        target: Audio

        function onVolumeChanged() {
            root.audioChanged();
        }
        function onMutedChanged() {
            root.audioChanged();
        }
        function onSourceVolumeChanged() {
            root.microphoneChanged();
        }
        function onSourceMutedChanged() {
            root.microphoneChanged();
        }
        function onSinkChanged() {
            root.audioInitialized = false;
            Qt.callLater(root.initialize);
        }
        function onSourceChanged() {
            root.microphoneInitialized = false;
            Qt.callLater(root.initialize);
        }
    }

    Connections {
        target: Brightness

        function onAvailableChanged() {
            Qt.callLater(() => root.brightnessInitialized = Brightness.available);
        }
        function onBrightnessChanged() {
            if (root.brightnessInitialized && Brightness.available)
                root.show("brightness", Brightness.brightness, false);
            root.brightnessInitialized = Brightness.available;
        }
    }

    Component.onCompleted: initialize()

    Timer {
        id: deadline
        interval: 1500
        onTriggered: root.visible = false
    }
}

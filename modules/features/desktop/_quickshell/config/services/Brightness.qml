pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    property var ddcMonitors: []
    property string lastError: ""
    property bool ddcHandled: false
    readonly property var ddcMap: {
        const map = {};
        for (const monitor of ddcMonitors)
            map[monitor.connector] = monitor;
        return map;
    }
    readonly property var monitors: variants.instances
    readonly property var active: monitors.find(monitor => monitor.screen.name === Hypr.focusedMonitor?.name) ?? monitors[0] ?? null
    readonly property real brightness: active?.brightness ?? 0
    readonly property bool available: monitors.some(monitor => monitor.ready)
    readonly property bool ready: active?.ready ?? false

    signal changed()

    function monitorFor(screen: var): var {
        return monitors.find(monitor => monitor.screen === screen) ?? null;
    }

    function monitorForName(name: string): var {
        return monitors.find(monitor => monitor.screen.name === name) ?? null;
    }

    function set(value: real): bool {
        if (!active?.ready || !Number.isFinite(value))
            return false;
        active.setBrightness(value);
        return true;
    }

    function increment(amount: real): bool {
        return set(brightness + (Number.isFinite(amount) ? amount : 0.05));
    }

    function decrement(amount: real): bool {
        return set(brightness - (Number.isFinite(amount) ? amount : 0.05));
    }

    function setFor(name: string, value: real): bool {
        const monitor = monitorForName(name);
        if (!monitor?.ready || !Number.isFinite(value))
            return false;
        monitor.setBrightness(value);
        return true;
    }

    function initializeMonitors(index: int): void {
        if (index >= monitors.length)
            return;
        monitors[index].initialize();
    }

    function parseDdcOutput(text: string): void {
        const blocks = text.trim().split(/\n\s*\n/).filter(block => block.startsWith("Display "));
        const result = [];
        for (const block of blocks) {
            const connector = block.match(/DRM connector:\s*(\S+)/)?.[1]?.replace(/^card\d+-/, "") ?? "";
            const bus = block.match(/I2C bus:\s*\/dev\/i2c-(\d+)/)?.[1] ?? "";
            if (connector && bus)
                result.push({
                    connector: connector,
                    busNum: bus
                });
        }
        ddcMonitors = result;
    }

    function handleDdcFinished(): void {
        if (ddcHandled)
            return;
        ddcHandled = true;
        parseDdcOutput(ddcOutput.text);
        initializeMonitors(0);
    }

    Component.onCompleted: ddcProc.running = true

    onMonitorsChanged: {
        if (ddcHandled)
            Qt.callLater(() => root.initializeMonitors(0));
    }

    Variants {
        id: variants
        model: Quickshell.screens

        Monitor {}
    }

    Process {
        id: ddcProc
        command: [Config.executable("ddcutil"), "detect", "--brief"]

        stdout: StdioCollector {
            id: ddcOutput
        }

        onExited: (code, status) => {
            root.handleDdcFinished();
        }

        onRunningChanged: {
            if (!running)
                root.handleDdcFinished();
        }
    }

    component Monitor: QtObject {
        id: monitor
        required property var modelData
        readonly property var screen: modelData
        readonly property bool isDdc: root.ddcMap[screen.name] !== undefined
        readonly property string busNum: root.ddcMap[screen.name]?.busNum ?? ""
        property bool ready: false
        property real brightness: 0
        property real rawMaxBrightness: 100

        readonly property Process initProc: Process {
            stdout: StdioCollector {
                id: initOutput

                onStreamFinished: {
                    const text = initOutput.text.trim();
                    const values = text.split(/\s+/).map(Number).filter(value => Number.isFinite(value));
                    if (values.length < 2)
                        return;
                    const maximum = values[values.length - 1];
                    const current = values[values.length - 2];
                    if (maximum <= 0)
                        return;
                    monitor.rawMaxBrightness = maximum;
                    monitor.brightness = Math.max(0, Math.min(1, current / maximum));
                    monitor.ready = true;
                    root.lastError = "";
                }
            }

            onExited: (code, status) => {
                if (code !== 0 && !monitor.ready)
                    root.lastError = "Unable to read brightness for " + monitor.screen.name;
                root.initializeMonitors(root.monitors.indexOf(monitor) + 1);
            }
        }

        readonly property Process setProc: Process {
            onExited: (code, status) => {
                root.lastError = code === 0 ? "" : "Unable to set brightness for " + monitor.screen.name;
            }
        }

        readonly property Timer setTimer: Timer {
            interval: monitor.isDdc ? 300 : 0
            onTriggered: monitor.syncBrightness()
        }

        function initialize(): void {
            monitor.ready = false;
            if (monitor.isDdc) {
                initProc.command = [Config.executable("ddcutil"), "-b", monitor.busNum, "getvcp", "10", "--brief"];
            } else {
                const brightnessctl = Config.executable("brightnessctl");
                initProc.command = [Config.executable("bash"), "-c", `${brightnessctl} g; ${brightnessctl} m`];
            }
            initProc.running = true;
        }

        function setBrightness(value: real): void {
            if (!Number.isFinite(value))
                return;
            monitor.brightness = Math.max(0, Math.min(1, value));
            root.changed();
            setTimer.restart();
        }

        function syncBrightness(): void {
            if (!monitor.ready)
                return;
            const value = Math.max(0, Math.min(1, monitor.brightness));
            if (monitor.isDdc) {
                const raw = Math.max(1, Math.round(value * monitor.rawMaxBrightness));
                setProc.exec([Config.executable("ddcutil"), "-b", monitor.busNum, "setvcp", "10", String(raw)]);
            } else {
                const percent = Math.max(1, Math.round(value * 100));
                setProc.exec([Config.executable("brightnessctl"), "--class", "backlight", "s", percent + "%"]);
            }
        }
    }

    IpcHandler {
        target: "brightness"

        function get(): real {
            return root.brightness;
        }

        function getFor(name: string): real {
            return root.monitorForName(name)?.brightness ?? -1;
        }

        function set(value: real): bool {
            return root.set(value);
        }

        function setFor(name: string, value: real): bool {
            return root.setFor(name, value);
        }

        function increment(amount: real): bool {
            return root.increment(amount);
        }

        function decrement(amount: real): bool {
            return root.decrement(amount);
        }

        function list(): string {
            return JSON.stringify(root.monitors.map(monitor => ({
                    name: monitor.screen.name,
                    brightness: monitor.brightness,
                    ready: monitor.ready,
                    ddc: monitor.isDdc
                })));
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.core

Singleton {
    id: root

    readonly property var batteries: UPower.devices.values.filter(device => device.isLaptopBattery && device.isPresent)
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: batteries.length > 0
    readonly property bool usingBattery: UPower.onBattery
    readonly property real batteryLevel: hasBattery ? battery.percentage : 0
    readonly property int batteryState: hasBattery ? battery.state : UPowerDeviceState.Unknown
    readonly property real energyRate: hasBattery ? battery.changeRate : 0
    readonly property real timeToEmpty: hasBattery ? battery.timeToEmpty : 0
    readonly property real timeToFull: hasBattery ? battery.timeToFull : 0
    readonly property real batteryHealth: {
        for (const device of batteries) {
            if (!device.healthSupported)
                continue;
            const health = device.healthPercentage;
            return health <= 1 ? health : health / 100;
        }
        return 0;
    }

    property real cpuUsage: 0
    property real memoryUsed: 0
    property real memoryTotal: 0
    property real swapUsed: 0
    property real swapTotal: 0
    property list<real> cpuHistory: []
    property list<real> memoryHistory: []
    property list<real> swapHistory: []
    property int historyLength: 60
    property bool ready: false
    property string lastError: ""
    property var previousSample: null

    readonly property real memoryUsedRatio: memoryTotal > 0 ? memoryUsed / memoryTotal : 0
    readonly property real swapUsedRatio: swapTotal > 0 ? swapUsed / swapTotal : 0

    function pushHistory(history: var, value: real): var {
        const next = history.concat([value]);
        return next.length > historyLength ? next.slice(next.length - historyLength) : next;
    }

    function sample(): void {
        try {
            cpu.reload();
            memory.reload();

            const counters = cpu.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            if (counters.length !== 8 || counters.some(value => !Number.isFinite(value)))
                throw new Error("Invalid CPU statistics");

            const total = counters.reduce((sum, value) => sum + value, 0);
            const idle = counters[3] + counters[4];
            const meminfo = memory.text();
            const memoryTotalKb = Number(meminfo.match(/^MemTotal:\s+(\d+)/m)?.[1]);
            const memoryAvailableKb = Number(meminfo.match(/^MemAvailable:\s+(\d+)/m)?.[1]);
            const swapTotalKb = Number(meminfo.match(/^SwapTotal:\s+(\d+)/m)?.[1] ?? 0);
            const swapFreeKb = Number(meminfo.match(/^SwapFree:\s+(\d+)/m)?.[1] ?? 0);

            if (!(memoryTotalKb > 0) || !Number.isFinite(memoryAvailableKb))
                throw new Error("Invalid memory statistics");

            if (previousSample && total > previousSample.total)
                cpuUsage = Math.max(0, Math.min(1, 1 - (idle - previousSample.idle) / (total - previousSample.total)));

            previousSample = {
                total: total,
                idle: idle
            };

            memoryTotal = memoryTotalKb * 1024;
            memoryUsed = (memoryTotalKb - memoryAvailableKb) * 1024;
            swapTotal = swapTotalKb * 1024;
            swapUsed = (swapTotalKb - swapFreeKb) * 1024;

            cpuHistory = pushHistory(cpuHistory, cpuUsage);
            memoryHistory = pushHistory(memoryHistory, memoryUsedRatio);
            swapHistory = pushHistory(swapHistory, swapUsedRatio);
            ready = true;
            lastError = "";
        } catch (exception) {
            lastError = "System statistics unavailable";
        }
    }

    FileView {
        id: cpu
        path: "/proc/stat"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: memory
        path: "/proc/meminfo"
        blockLoading: true
        printErrors: false
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    IpcHandler {
        target: "resources"

        function status(): string {
            return JSON.stringify({
                ready: root.ready,
                cpu: root.cpuUsage,
                memoryUsed: root.memoryUsed,
                memoryTotal: root.memoryTotal,
                memoryUsedRatio: root.memoryUsedRatio,
                swapUsed: root.swapUsed,
                swapTotal: root.swapTotal,
                swapUsedRatio: root.swapUsedRatio,
                hasBattery: root.hasBattery,
                batteryLevel: root.batteryLevel,
                batteryState: root.batteryState,
                onBattery: root.usingBattery,
                batteryHealth: root.batteryHealth,
                error: root.lastError
            });
        }

        function history(): string {
            return JSON.stringify({
                cpu: root.cpuHistory,
                memory: root.memoryHistory,
                swap: root.swapHistory
            });
        }
    }
}

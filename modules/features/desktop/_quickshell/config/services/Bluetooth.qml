pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth as Native
import qs.core

Singleton {
    id: root

    readonly property var adapters: Native.Bluetooth.adapters
    readonly property var devices: Native.Bluetooth.devices
    readonly property var adapter: Native.Bluetooth.defaultAdapter
    readonly property var connectedDevices: devices.values.filter(device => device.connected).sort(sortDevices)
    readonly property var pairedDevices: devices.values.filter(device => device.paired && !device.connected).sort(sortDevices)
    readonly property var availableDevices: devices.values.filter(device => !device.paired && !device.connected).sort(sortDevices)
    readonly property bool available: adapters.values.length > 0

    property bool busy: false
    property string lastError: ""
    property var pendingDevice: null
    property string pendingOperation: ""
    property var scanningAdapters: []

    signal operationFinished(string operation, bool success)

    function sortDevices(a, b): int {
        return a.name.localeCompare(b.name);
    }

    function fail(operation: string, message: string): bool {
        lastError = message;
        operationFinished(operation, false);
        return false;
    }

    function succeed(operation: string): bool {
        lastError = "";
        operationFinished(operation, true);
        return true;
    }

    function setEnabled(target: var, enabled: bool): bool {
        if (!adapters.values.includes(target))
            return fail("enabled", "Bluetooth adapter no longer exists");
        target.enabled = enabled;
        return succeed("enabled");
    }

    function scan(target: var): bool {
        if (!adapters.values.includes(target) || !target.enabled)
            return fail("scan", "Bluetooth adapter unavailable or disabled");
        if (!target.discovering) {
            target.discovering = true;
            if (!scanningAdapters.includes(target))
                scanningAdapters = scanningAdapters.concat([target]);
        }
        scanDeadline.restart();
        return succeed("scan");
    }

    function stopScan(): void {
        scanningAdapters.forEach(item => {
            if (item && adapters.values.includes(item))
                item.discovering = false;
        });
        scanningAdapters = [];
        scanDeadline.stop();
    }

    function operate(device: var, operation: string): bool {
        if (busy || !devices.values.includes(device))
            return fail(operation, "Bluetooth device unavailable or another operation is running");
        if (!["connect", "disconnect", "pair", "forget"].includes(operation))
            return fail(operation, "Unsupported Bluetooth operation");
        if ((operation === "connect" && device.connected) || (operation === "disconnect" && !device.connected) || (operation === "pair" && device.paired))
            return succeed(operation);

        pendingDevice = device;
        pendingOperation = operation;
        busy = true;
        lastError = "";
        deadline.restart();
        device[operation]();
        return true;
    }

    function connect(device: var): bool {
        return operate(device, "connect");
    }

    function disconnect(device: var): bool {
        return operate(device, "disconnect");
    }

    function pair(device: var): bool {
        return operate(device, "pair");
    }

    function forget(device: var): bool {
        return operate(device, "forget");
    }

    function cancelPair(): bool {
        if (pendingOperation !== "pair" || !pendingDevice)
            return fail("cancelPair", "No pairing operation is running");
        pendingDevice.cancelPair();
        finish(false, "Pairing cancelled");
        return true;
    }

    function finish(success: bool, message: string): void {
        if (!busy)
            return;
        const operation = pendingOperation;
        deadline.stop();
        busy = false;
        pendingDevice = null;
        pendingOperation = "";
        if (success)
            succeed(operation);
        else
            fail(operation, message);
    }

    function checkState(): void {
        if (!busy || !pendingDevice)
            return;
        if ((pendingOperation === "connect" && pendingDevice.connected) || (pendingOperation === "disconnect" && !pendingDevice.connected) || (pendingOperation === "pair" && pendingDevice.paired) || (pendingOperation === "forget" && !pendingDevice.paired))
            finish(true, "");
    }

    function findDevice(address: string): var {
        return devices.values.find(device => device.address === address) ?? null;
    }

    function findAdapter(id: string): var {
        if (!id)
            return adapter;
        return adapters.values.find(item => item.adapterId === id || item.dbusPath === id) ?? null;
    }

    onAvailableChanged: {
        if (!available && busy)
            finish(false, "Bluetooth adapter disappeared");
    }

    Connections {
        target: root.pendingDevice

        function onConnectedChanged() {
            root.checkState();
        }
        function onPairedChanged() {
            root.checkState();
        }
        function onStateChanged() {
            root.checkState();
        }
    }

    Connections {
        target: Native.Bluetooth.devices

        function onValuesChanged() {
            if (root.busy && (!root.pendingDevice || !root.devices.values.includes(root.pendingDevice)))
                root.finish(root.pendingOperation === "forget", "Bluetooth device disappeared");
        }
    }

    Timer {
        id: deadline
        interval: 60000
        onTriggered: {
            if (root.pendingOperation === "pair" && root.pendingDevice)
                root.pendingDevice.cancelPair();
            root.finish(false, "Bluetooth operation timed out or was rejected");
        }
    }

    Timer {
        id: scanDeadline
        interval: 15000
        onTriggered: root.stopScan()
    }

    Component.onDestruction: stopScan()

    IpcHandler {
        target: "bluetooth"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                enabled: root.adapter?.enabled ?? false,
                busy: root.busy,
                error: root.lastError,
                connected: root.connectedDevices.length,
                paired: root.pairedDevices.length
            });
        }

        function list(): string {
            return JSON.stringify({
                adapters: root.adapters.values.map(item => ({
                    id: item.adapterId,
                    name: item.name,
                    enabled: item.enabled,
                    discovering: item.discovering
                })),
                devices: root.devices.values.map(device => ({
                    address: device.address,
                    name: device.name,
                    connected: device.connected,
                    paired: device.paired,
                    state: device.state,
                    battery: device.batteryAvailable ? device.battery : -1
                }))
            });
        }

        function enable(adapterId: string, enabled: bool): bool {
            const target = root.findAdapter(adapterId);
            return target ? root.setEnabled(target, enabled) : false;
        }

        function scan(adapterId: string): bool {
            const target = root.findAdapter(adapterId);
            return target ? root.scan(target) : false;
        }

        function stopScan(): void {
            root.stopScan();
        }

        function connect(address: string): bool {
            const device = root.findDevice(address);
            return device ? root.connect(device) : false;
        }

        function disconnect(address: string): bool {
            const device = root.findDevice(address);
            return device ? root.disconnect(device) : false;
        }

        function pair(address: string): bool {
            const device = root.findDevice(address);
            return device ? root.pair(device) : false;
        }

        function forget(address: string): bool {
            const device = root.findDevice(address);
            return device ? root.forget(device) : false;
        }

        function cancelPair(): bool {
            return root.cancelPair();
        }
    }
}

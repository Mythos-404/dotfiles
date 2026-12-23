pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking as Native
import qs.core

Singleton {
    id: root

    readonly property var devices: Native.Networking.devices
    readonly property var wifiDevices: devices.values.filter(device => device.type === Native.DeviceType.Wifi)
    readonly property var wiredDevices: devices.values.filter(device => device.type === Native.DeviceType.Wired)
    readonly property bool wifiEnabled: Native.Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Native.Networking.wifiHardwareEnabled
    readonly property int connectivity: Native.Networking.connectivity
    readonly property var networks: wifiDevices.reduce((result, device) => result.concat(Array.from(device.networks.values)), [])
    readonly property var activeWifiNetworks: wifiDevices.reduce((result, device) => result.concat(Array.from(device.networks.values)), []).filter(network => network.connected)
    readonly property var activeNetworks: devices.values.reduce((result, device) => result.concat(Array.from(device.networks.values)), []).filter(network => network.connected)
    readonly property bool available: Native.Networking.backend !== Native.NetworkBackendType.None

    property bool busy: false
    property string lastError: ""
    property var pendingNetwork: null
    property string pendingOperation: ""
    property bool scanning: false
    property var scanningDevices: []

    signal passwordRequired(var network)
    signal operationFinished(string operation, bool success)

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

    function setWifiEnabled(enabled: bool): bool {
        if (!available || wifiDevices.length === 0 || (enabled && !wifiHardwareEnabled))
            return fail("wifiEnabled", "Wi-Fi adapter unavailable or hardware blocked");
        if (!enabled)
            stopScan();
        Native.Networking.wifiEnabled = enabled;
        return succeed("wifiEnabled");
    }

    function scan(): bool {
        if (!available || !wifiEnabled || !wifiDevices.length)
            return fail("scan", "Wi-Fi unavailable or disabled");
        wifiDevices.forEach(device => {
            if (!device.scannerEnabled) {
                device.scannerEnabled = true;
                if (!scanningDevices.includes(device))
                    scanningDevices = scanningDevices.concat([device]);
            }
        });
        scanning = true;
        scanDeadline.restart();
        return succeed("scan");
    }

    function stopScan(): void {
        scanningDevices.forEach(device => {
            if (device && wifiDevices.includes(device))
                device.scannerEnabled = false;
        });
        scanningDevices = [];
        scanning = false;
        scanDeadline.stop();
    }

    function connectNetwork(network: var, password: string): bool {
        if (busy)
            return fail("connect", "A connection operation is already running");
        if (!available || !networks.includes(network))
            return fail("connect", "Network no longer exists");
        const psk = [Native.WifiSecurityType.WpaPsk, Native.WifiSecurityType.Wpa2Psk, Native.WifiSecurityType.Sae].includes(network.security);
        if (!network.known && !psk && ![Native.WifiSecurityType.Open, Native.WifiSecurityType.Owe].includes(network.security))
            return fail("connect", "This Wi-Fi authentication type is not supported");
        if (network.connected)
            return succeed("connect");

        pendingNetwork = network;
        pendingOperation = "connect";
        lastError = "";
        busy = true;
        deadline.restart();
        if (password && psk)
            network.connectWithPsk(password);
        else
            network.connect();
        return true;
    }

    function disconnectNetwork(network: var): bool {
        if (busy || !activeNetworks.includes(network))
            return fail("disconnect", "Network unavailable or another operation is running");
        pendingNetwork = network;
        pendingOperation = "disconnect";
        lastError = "";
        busy = true;
        deadline.restart();
        network.disconnect();
        return true;
    }

    function toggleWiredDevice(device: var): bool {
        if (!available || !device || !wiredDevices.includes(device))
            return fail("wired", "Wired adapter unavailable");
        if (device.connected) {
            device.disconnect();
            return succeed("wired");
        }
        const profile = device.network ?? (device.networks?.values?.length > 0 ? device.networks.values[0] : null);
        if (!profile)
            return fail("wired", "No wired connection profile available");
        profile.connect();
        return succeed("wired");
    }

    function finish(success: bool, message: string): void {
        if (!busy)
            return;
        const operation = pendingOperation;
        deadline.stop();
        busy = false;
        pendingNetwork = null;
        pendingOperation = "";
        if (success)
            succeed(operation);
        else
            fail(operation, message);
    }

    Connections {
        target: root.pendingNetwork

        function onStateChanged() {
            if (root.pendingOperation === "connect" && root.pendingNetwork.connected)
                root.finish(true, "");
            else if (root.pendingOperation === "disconnect" && root.pendingNetwork.state === Native.ConnectionState.Disconnected)
                root.finish(true, "");
        }

        function onConnectionFailed(reason) {
            const network = root.pendingNetwork;
            root.finish(false, Native.ConnectionFailReason.toString(reason));
            if (reason === Native.ConnectionFailReason.NoSecrets)
                root.passwordRequired(network);
        }
    }

    onNetworksChanged: {
        if (busy && pendingNetwork && !networks.includes(pendingNetwork) && pendingOperation === "connect")
            finish(false, "Network disappeared");
    }

    onAvailableChanged: {
        if (!available)
            stopScan();
        if (!available && busy)
            finish(false, "Network backend disappeared");
    }

    onPendingNetworkChanged: {
        if (busy && !pendingNetwork)
            finish(false, "Network disappeared");
    }

    Timer {
        id: deadline
        interval: 45000
        onTriggered: root.finish(false, "Network operation timed out")
    }

    Timer {
        id: scanDeadline
        interval: 15000
        onTriggered: root.stopScan()
    }

    Component.onDestruction: stopScan()

    IpcHandler {
        target: "network"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                wifiEnabled: root.wifiEnabled,
                wifiHardwareEnabled: root.wifiHardwareEnabled,
                connectivity: root.connectivity,
                scanning: root.scanning,
                busy: root.busy,
                error: root.lastError
            });
        }

        function list(): string {
            return JSON.stringify(root.networks.map(network => ({
                    name: network.name,
                    connected: network.connected,
                    known: network.known,
                    security: network.security,
                    strength: network.signalStrength ?? 0
                })));
        }

        function devices(): string {
            return JSON.stringify(root.devices.values.map(device => ({
                    name: device.name,
                    type: device.type,
                    connected: device.connected,
                    state: device.state,
                    networks: device.networks.values.map(network => ({
                        name: network.name,
                        connected: network.connected,
                        state: network.state
                    }))
                })));
        }

        function scan(): bool {
            return root.scan();
        }

        function stopScan(): void {
            root.stopScan();
        }

        function setWifiEnabled(enabled: bool): bool {
            return root.setWifiEnabled(enabled);
        }

        function connect(name: string, password: string): bool {
            const network = root.networks.find(item => item.name === name);
            return network ? root.connectNetwork(network, password) : root.fail("connect", "Network not found");
        }

        function disconnect(name: string): bool {
            const network = root.activeNetworks.find(item => item.name === name);
            return network ? root.disconnectNetwork(network) : root.fail("disconnect", "Network is not active");
        }
    }
}

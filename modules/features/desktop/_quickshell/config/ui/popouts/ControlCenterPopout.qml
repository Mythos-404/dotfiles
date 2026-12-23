import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    implicitWidth: 392
    implicitHeight: mainCol.implicitHeight + 28

    property string expandedDrawer: "" // "" | "wifi" | "wired" | "bluetooth" | "sinks"
    property string pendingPowerAction: "" // "" | "suspend" | "logout" | "reboot" | "poweroff"
    property var passwordTargetNetwork: null

    readonly property bool hasWifi: Network.wifiDevices.length > 0
    readonly property bool hasWired: Network.wiredDevices.length > 0
    readonly property bool wifiConnected: Network.wifiDevices.some(d => d.connected)
    readonly property bool wiredConnected: Network.wiredDevices.some(d => d.connected)
    readonly property bool wiredHasLink: Network.wiredDevices.some(d => d.hasLink)
    readonly property var primaryWiredDevice: Network.wiredDevices.find(d => d.connected) ?? Network.wiredDevices.find(d => d.hasLink) ?? Network.wiredDevices[0] ?? null
    readonly property string activeWifiSsid: Network.activeWifiNetworks.length > 0 ? Network.activeWifiNetworks[0].name : ""
    readonly property bool btEnabled: Bluetooth.available && (Bluetooth.adapter?.enabled ?? false)
    readonly property bool btConnected: Bluetooth.available && Bluetooth.connectedDevices.length > 0

    readonly property string wifiSubtitle: {
        if (!hasWifi)
            return "无无线网卡";
        if (!Network.wifiEnabled)
            return "已关闭";
        if (wifiConnected && activeWifiSsid.length > 0)
            return activeWifiSsid;
        return "已开启 · 未连接";
    }

    readonly property string wiredSubtitle: {
        if (!hasWired || !primaryWiredDevice)
            return "无有线网卡";
        const devName = primaryWiredDevice.name || "以太网";
        if (primaryWiredDevice.connected) {
            const spd = primaryWiredDevice.linkSpeed ?? 0;
            if (spd >= 1000) {
                const gbps = (spd / 1000);
                return devName + " · " + (Number.isInteger(gbps) ? gbps : gbps.toFixed(1)) + "Gbps";
            }
            if (spd > 0)
                return devName + " · " + spd + "Mbps";
            return devName + " · 已连接";
        }
        if (primaryWiredDevice.hasLink)
            return devName + " · 已插线未连接";
        return devName + " · 未插网线";
    }

    readonly property var sortedWifiNetworks: {
        const seen = {};
        const list = [];
        for (const net of Network.networks) {
            if (!net || !net.name)
                continue;
            const prev = seen[net.name];
            if (!prev || net.connected || (!prev.connected && (net.signalStrength ?? 0) > (prev.signalStrength ?? 0))) {
                seen[net.name] = net;
            }
        }
        for (const k of Object.keys(seen))
            list.push(seen[k]);
        return list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return (b.signalStrength ?? 0) - (a.signalStrength ?? 0);
        }).slice(0, 12);
    }

    readonly property var bluetoothList: Bluetooth.connectedDevices.concat(Bluetooth.pairedDevices, Bluetooth.availableDevices.slice(0, 8))

    function formatLinkSpeed(speed: int): string {
        if (!(speed > 0))
            return "";
        if (speed >= 1000) {
            const g = speed / 1000;
            return (Number.isInteger(g) ? g : g.toFixed(1)) + " Gbps";
        }
        return speed + " Mbps";
    }

    function toggleDrawer(name: string): void {
        expandedDrawer = expandedDrawer === name ? "" : name;
        if (expandedDrawer === "wifi" && Network.wifiEnabled && !Network.scanning)
            Network.scan();
        if (expandedDrawer === "bluetooth" && btEnabled && Bluetooth.adapter)
            Bluetooth.scan(Bluetooth.adapter);
    }

    function toggleColorMode(): void {
        if (!Theme.wallpaper)
            return;
        Quickshell.execDetached([
            Config.executable("wallpaper-set"),
            Theme.wallpaper,
            Appearance.dark ? "light" : "dark",
            Theme.scheme
        ]);
    }

    function powerActionLabel(action: string): string {
        switch (action) {
        case "suspend":
            return "睡眠";
        case "logout":
            return "注销会话";
        case "reboot":
            return "重启系统";
        case "poweroff":
            return "关闭电源";
        default:
            return "";
        }
    }

    Connections {
        target: Network
        function onPasswordRequired(network) {
            root.expandedDrawer = "wifi";
            root.passwordTargetNetwork = network;
            pwdInput.text = "";
            pwdInput.forceActiveFocus();
        }
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        // Top Header Bar (Theme Light/Dark + Random Wallpaper + Power Toggle)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                implicitWidth: 32
                implicitHeight: 32
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.minimumWidth: 32
                radius: 11
                color: Appearance.primaryContainer

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "tune"
                    filled: true
                    font.pixelSize: 18
                    color: Appearance.textOnPrimaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.rightMargin: 10
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: "控制中心"
                    font.pixelSize: Appearance.fontSizeNormal + 1
                    font.weight: Font.Bold
                    color: Appearance.textPrimary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Wallpapers.busy ? "Matugen 动态取色中..." : ((Appearance.dark ? "Dark" : "Light") + " · 图库 " + Wallpapers.files.length + " 张")
                    font.pixelSize: 10
                    color: Appearance.textSecondary
                }
            }

            IconButton {
                size: 30
                Layout.preferredWidth: 30
                Layout.minimumWidth: 30
                iconSize: 17
                tonal: true
                enabled: Theme.wallpaper.length > 0
                icon: Appearance.dark ? "light_mode" : "dark_mode"
                onClicked: root.toggleColorMode()
            }

            IconButton {
                size: 30
                Layout.preferredWidth: 30
                Layout.minimumWidth: 30
                iconSize: 17
                tonal: true
                icon: "photo_library"
                onClicked: ShellState.openLauncher("wallpapers")
            }

            IconButton {
                size: 30
                Layout.preferredWidth: 30
                Layout.minimumWidth: 30
                iconSize: 17
                tonal: true
                enabled: !Wallpapers.busy
                icon: Wallpapers.busy ? "hourglass_top" : "shuffle"
                onClicked: Wallpapers.randomize()
            }

            IconButton {
                size: 30
                Layout.preferredWidth: 30
                Layout.minimumWidth: 30
                iconSize: 17
                tonal: true
                icon: "lock"
                onClicked: Lock.lock()
            }

            IconButton {
                size: 30
                Layout.preferredWidth: 30
                Layout.minimumWidth: 30
                iconSize: 17
                tonal: true
                icon: "power_settings_new"
                color: Appearance.error
                active: ShellState.controlPowerOpen
                activeBackground: Appearance.errorContainer
                activeColor: Appearance.textOnErrorContainer
                onClicked: {
                    ShellState.controlPowerOpen = !ShellState.controlPowerOpen;
                    root.pendingPowerAction = "";
                }
            }
        }

        // Collapsible Power Session Strip (with 2-step confirmation protection)
        Rectangle {
            visible: ShellState.controlPowerOpen
            Layout.fillWidth: true
            implicitHeight: powerCol.implicitHeight + 18
            radius: Appearance.cardRadius
            color: Appearance.popupCard
            border.width: 1
            border.color: Qt.alpha(Appearance.error, 0.35)

            ColumnLayout {
                id: powerCol
                anchors.fill: parent
                anchors.margins: 9
                spacing: 8

                RowLayout {
                    visible: root.pendingPowerAction === ""
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { id: "lock", label: "锁屏", icon: "lock", show: true, instant: true },
                            { id: "suspend", label: "睡眠", icon: "bedtime", show: true, instant: false },
                            { id: "logout", label: "注销", icon: "logout", show: Compositor.canLogout, instant: false },
                            { id: "reboot", label: "重启", icon: "restart_alt", show: true, instant: false },
                            { id: "poweroff", label: "关机", icon: "power_settings_new", show: true, instant: false }
                        ]

                        Rectangle {
                            id: pwrBtn
                            required property var modelData
                            visible: modelData.show
                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 12
                            color: pwrMouse.containsMouse
                                ? (modelData.id === "poweroff" ? Appearance.errorContainer : Appearance.pillHover)
                                : Appearance.pillBackground

                            Row {
                                anchors.centerIn: parent
                                spacing: 5

                                MaterialIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: pwrBtn.modelData.icon
                                    font.pixelSize: 16
                                    color: pwrBtn.modelData.id === "poweroff" ? Appearance.error : Appearance.textPrimary
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: pwrBtn.modelData.label
                                    font.pixelSize: Appearance.fontSizeSmall
                                    font.weight: Font.Medium
                                    color: pwrBtn.modelData.id === "poweroff" ? Appearance.error : Appearance.textPrimary
                                }
                            }

                            MouseArea {
                                id: pwrMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (pwrBtn.modelData.instant) {
                                        ShellState.closePopout();
                                        Lock.lock();
                                    } else {
                                        root.pendingPowerAction = pwrBtn.modelData.id;
                                    }
                                }
                            }
                        }
                    }
                }

                // Confirmation Prompt
                RowLayout {
                    visible: root.pendingPowerAction !== ""
                    Layout.fillWidth: true
                    spacing: 8

                    MaterialIcon {
                        text: "warning"
                        filled: true
                        font.pixelSize: 18
                        color: Appearance.error
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "确认" + root.powerActionLabel(root.pendingPowerAction) + "？"
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Appearance.textPrimary
                    }

                    ActionButton {
                        text: "取消"
                        onClicked: root.pendingPowerAction = ""
                    }

                    ActionButton {
                        text: "确认"
                        danger: true
                        onClicked: {
                            const act = root.pendingPowerAction;
                            root.pendingPowerAction = "";
                            ShellState.closePopout();
                            Session.execute(act);
                        }
                    }
                }
            }
        }

        // 2x3 Feature Tiles Grid (Wireless & Wired completely separated!)
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            // 1. Dedicated Wireless Wi-Fi Tile
            QuickTile {
                icon: root.wifiConnected ? "wifi" : (Network.wifiEnabled ? "wifi_find" : "wifi_off")
                title: "无线网络"
                subtitle: root.wifiSubtitle
                tileEnabled: Network.available && root.hasWifi
                active: root.hasWifi && Network.wifiEnabled
                hasDrawer: root.hasWifi
                drawerOpen: root.expandedDrawer === "wifi"
                onToggled: Network.setWifiEnabled(!Network.wifiEnabled)
                onExpandClicked: root.toggleDrawer("wifi")
            }

            // 2. Dedicated Wired Ethernet Tile
            QuickTile {
                icon: root.wiredConnected ? "lan" : (root.wiredHasLink ? "settings_ethernet" : "cable")
                title: "有线网络"
                subtitle: root.wiredSubtitle
                tileEnabled: Network.available && root.hasWired
                active: root.wiredConnected
                hasDrawer: root.hasWired
                drawerOpen: root.expandedDrawer === "wired"
                onToggled: {
                    if (root.primaryWiredDevice)
                        Network.toggleWiredDevice(root.primaryWiredDevice);
                }
                onExpandClicked: root.toggleDrawer("wired")
            }

            // 3. Bluetooth Tile
            QuickTile {
                icon: root.btConnected ? "bluetooth_connected" : (root.btEnabled ? "bluetooth" : "bluetooth_disabled")
                title: "蓝牙"
                subtitle: root.btConnected ? Bluetooth.connectedDevices[0].name : (root.btEnabled ? "已开启" : (Bluetooth.available ? "已关闭" : "无适配器"))
                tileEnabled: Bluetooth.available
                active: root.btEnabled
                hasDrawer: Bluetooth.available
                drawerOpen: root.expandedDrawer === "bluetooth"
                onToggled: {
                    if (Bluetooth.adapter)
                        Bluetooth.setEnabled(Bluetooth.adapter, !Bluetooth.adapter.enabled);
                }
                onExpandClicked: root.toggleDrawer("bluetooth")
            }

            // 4. Game Mode Tile
            QuickTile {
                icon: "sports_esports"
                title: "游戏模式"
                subtitle: GameMode.enabled ? "低延迟已激活" : "动态模糊开启"
                tileEnabled: GameMode.available
                active: GameMode.enabled
                onToggled: GameMode.toggle()
            }

            // 5. Idle Inhibitor Tile
            QuickTile {
                icon: "coffee"
                title: "防息屏"
                subtitle: IdleInhibitor.enabled ? "保持屏幕常亮" : "遵循系统休眠"
                active: IdleInhibitor.enabled
                onToggled: IdleInhibitor.toggle()
            }

            // 6. Do Not Disturb Tile
            QuickTile {
                icon: Notifs.dnd ? "notifications_off" : "notifications_active"
                title: "勿扰模式"
                subtitle: Notifs.dnd ? "已静默弹窗" : "允许实时提醒"
                active: Notifs.dnd
                onToggled: Notifs.toggleDnd()
            }
        }

        // Inline Expandable Wireless Wi-Fi Drawer
        Rectangle {
            visible: root.expandedDrawer === "wifi"
            Layout.fillWidth: true
            implicitHeight: wifiCol.implicitHeight + 20
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            ColumnLayout {
                id: wifiCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        text: "可用无线网络 (Wi-Fi)"
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.Bold
                        color: Appearance.textPrimary
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ActionButton {
                        text: Network.scanning ? "扫描中..." : "刷新"
                        icon: "refresh"
                        onClicked: Network.scan()
                    }
                }

                // Inline Password Entry Box
                Rectangle {
                    visible: root.passwordTargetNetwork !== null
                    Layout.fillWidth: true
                    implicitHeight: pwdCol.implicitHeight + 14
                    radius: 12
                    color: Appearance.pillBackground

                    ColumnLayout {
                        id: pwdCol
                        anchors.fill: parent
                        anchors.margins: 7
                        spacing: 6

                        StyledText {
                            Layout.fillWidth: true
                            text: "输入密码连接 " + (root.passwordTargetNetwork?.name ?? "")
                            font.pixelSize: Appearance.fontSizeTiny
                            font.weight: Font.DemiBold
                            color: Appearance.primary
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 28
                                radius: 9
                                color: Appearance.surfaceContainerLowest
                                border.width: 1
                                border.color: Appearance.outlineVariant

                                TextInput {
                                    id: pwdInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    color: Appearance.textPrimary
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall
                                    clip: true
                                    onAccepted: {
                                        if (root.passwordTargetNetwork) {
                                            Network.connectNetwork(root.passwordTargetNetwork, text);
                                            root.passwordTargetNetwork = null;
                                        }
                                    }
                                }
                            }

                            ActionButton {
                                text: "取消"
                                onClicked: root.passwordTargetNetwork = null
                            }

                            ActionButton {
                                text: "连接"
                                primary: true
                                onClicked: {
                                    if (root.passwordTargetNetwork) {
                                        Network.connectNetwork(root.passwordTargetNetwork, pwdInput.text);
                                        root.passwordTargetNetwork = null;
                                    }
                                }
                            }
                        }
                    }
                }

                StyledText {
                    visible: !Network.wifiEnabled
                    text: "无线网卡已关闭，点击上方磁贴即可开启"
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textMuted
                }

                StyledText {
                    visible: Network.lastError.length > 0
                    Layout.fillWidth: true
                    text: Network.lastError
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.error
                    wrapMode: Text.Wrap
                }

                Repeater {
                    model: Network.wifiEnabled ? root.sortedWifiNetworks : []

                    Rectangle {
                        id: netRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 10
                        color: netMouse.containsMouse ? Appearance.pillHover : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            MaterialIcon {
                                text: "wifi"
                                filled: netRow.modelData.connected
                                font.pixelSize: 16
                                color: netRow.modelData.connected ? Appearance.primary : Appearance.textSecondary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: netRow.modelData.name
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: netRow.modelData.connected ? Font.DemiBold : Font.Normal
                                color: netRow.modelData.connected ? Appearance.primary : Appearance.textPrimary
                            }

                            StyledText {
                                text: netRow.modelData.connected ? "已连接" : (Math.round((netRow.modelData.signalStrength ?? 0) * 100) + "%")
                                font.family: Appearance.numberFontFamily
                                font.pixelSize: 10
                                color: netRow.modelData.connected ? Appearance.primary : Appearance.textMuted
                            }
                        }

                        MouseArea {
                            id: netMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const net = netRow.modelData;
                                if (net.connected) {
                                    Network.disconnectNetwork(net);
                                } else if (!net.known && net.security !== 0) {
                                    root.passwordTargetNetwork = net;
                                    pwdInput.text = "";
                                    pwdInput.forceActiveFocus();
                                } else {
                                    Network.connectNetwork(net, "");
                                }
                            }
                        }
                    }
                }
            }
        }

        // Inline Expandable Wired Ethernet Devices Drawer
        Rectangle {
            visible: root.expandedDrawer === "wired"
            Layout.fillWidth: true
            implicitHeight: wiredCol.implicitHeight + 20
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            ColumnLayout {
                id: wiredCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                StyledText {
                    text: "有线以太网接口"
                    font.pixelSize: Appearance.fontSizeSmall
                    font.weight: Font.Bold
                    color: Appearance.textPrimary
                }

                Repeater {
                    model: Network.wiredDevices

                    Rectangle {
                        id: wiredRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 10
                        color: wiredMouse.containsMouse ? Appearance.pillHover : Appearance.pillBackground

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            MaterialIcon {
                                text: wiredRow.modelData.connected ? "lan" : "cable"
                                filled: wiredRow.modelData.connected
                                font.pixelSize: 17
                                color: wiredRow.modelData.connected ? Appearance.primary : Appearance.textMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: (wiredRow.modelData.name || "Ethernet") + (wiredRow.modelData.network?.name ? (" · " + wiredRow.modelData.network.name) : "")
                                    font.pixelSize: Appearance.fontSizeSmall
                                    font.weight: wiredRow.modelData.connected ? Font.DemiBold : Font.Normal
                                    color: wiredRow.modelData.connected ? Appearance.primary : Appearance.textPrimary
                                }

                                StyledText {
                                    readonly property string spdTxt: root.formatLinkSpeed(wiredRow.modelData.linkSpeed ?? 0)
                                    text: wiredRow.modelData.connected
                                        ? ("已连接" + (spdTxt.length > 0 ? " · 速率 " + spdTxt : ""))
                                        : (wiredRow.modelData.hasLink ? "网线已接入 · 未激活连接" : "未检测到网线载波")
                                    font.pixelSize: 10
                                    color: Appearance.textSecondary
                                }
                            }

                            StyledText {
                                text: wiredRow.modelData.connected ? "断开" : (wiredRow.modelData.hasLink ? "连接" : "离线")
                                font.pixelSize: Appearance.fontSizeTiny
                                font.weight: Font.Medium
                                color: wiredRow.modelData.connected ? Appearance.error : (wiredRow.modelData.hasLink ? Appearance.primary : Appearance.textMuted)
                            }
                        }

                        MouseArea {
                            id: wiredMouse
                            anchors.fill: parent
                            enabled: wiredRow.modelData.connected || wiredRow.modelData.hasLink
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: Network.toggleWiredDevice(wiredRow.modelData)
                        }
                    }
                }
            }
        }

        // Inline Expandable Bluetooth Devices Drawer
        Rectangle {
            visible: root.expandedDrawer === "bluetooth"
            Layout.fillWidth: true
            implicitHeight: btCol.implicitHeight + 20
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            ColumnLayout {
                id: btCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        text: "蓝牙设备"
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.Bold
                        color: Appearance.textPrimary
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ActionButton {
                        text: (Bluetooth.adapter?.discovering ?? false) ? "搜索中..." : "搜索"
                        icon: "bluetooth_searching"
                        onClicked: {
                            if (Bluetooth.adapter)
                                Bluetooth.scan(Bluetooth.adapter);
                        }
                    }
                }

                StyledText {
                    visible: root.bluetoothList.length === 0
                    text: root.btEnabled ? "未发现蓝牙设备" : "蓝牙已关闭"
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textMuted
                }

                Repeater {
                    model: root.bluetoothList

                    Rectangle {
                        id: btRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 10
                        color: btMouse.containsMouse ? Appearance.pillHover : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            MaterialIcon {
                                text: btRow.modelData.connected ? "bluetooth_connected" : "bluetooth"
                                filled: btRow.modelData.connected
                                font.pixelSize: 16
                                color: btRow.modelData.connected ? Appearance.primary : Appearance.textSecondary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: btRow.modelData.name || btRow.modelData.address
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal
                                color: btRow.modelData.connected ? Appearance.primary : Appearance.textPrimary
                            }

                            StyledText {
                                visible: btRow.modelData.batteryAvailable
                                text: Math.round((btRow.modelData.battery <= 1 ? btRow.modelData.battery * 100 : btRow.modelData.battery)) + "%"
                                font.family: Appearance.numberFontFamily
                                font.pixelSize: 10
                                color: Appearance.tertiary
                            }

                            StyledText {
                                text: btRow.modelData.connected ? "断开" : (btRow.modelData.paired ? "连接" : "配对")
                                font.pixelSize: 10
                                color: Appearance.textSecondary
                            }
                        }

                        MouseArea {
                            id: btMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const dev = btRow.modelData;
                                if (dev.connected)
                                    Bluetooth.disconnect(dev);
                                else if (dev.paired)
                                    Bluetooth.connect(dev);
                                else
                                    Bluetooth.pair(dev);
                            }
                        }
                    }
                }
            }
        }

        // Sliders Card: Speaker Volume (with Sink Selector) + Mic + DDC Brightness
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: slidersCol.implicitHeight + 22
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            ColumnLayout {
                id: slidersCol
                anchors.fill: parent
                anchors.margins: 11
                spacing: 8

                // Audio Output Slider
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    IconButton {
                        size: 28
                        iconSize: 18
                        icon: (Audio.muted || Audio.volume <= 0.005) ? "volume_off" : (Audio.volume < 0.5 ? "volume_down" : "volume_up")
                        filled: !Audio.muted
                        color: Audio.muted ? Appearance.error : Appearance.primary
                        onClicked: Audio.setMuted(!Audio.muted)
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        value: Audio.volume
                        muted: Audio.muted
                        onMoved: v => Audio.setVolume(v)
                    }

                    StyledText {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: Audio.muted ? "Mute" : Math.round(Audio.volume * 100) + "%"
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: Font.DemiBold
                        color: Audio.muted ? Appearance.error : Appearance.textSecondary
                    }

                    IconButton {
                        visible: Audio.sinks.length > 1
                        size: 24
                        iconSize: 16
                        icon: root.expandedDrawer === "sinks" ? "expand_less" : "speaker"
                        active: root.expandedDrawer === "sinks"
                        onClicked: root.toggleDrawer("sinks")
                    }
                }

                // Expandable Output Sink Selector
                ColumnLayout {
                    visible: root.expandedDrawer === "sinks" && Audio.sinks.length > 1
                    Layout.fillWidth: true
                    spacing: 3

                    Repeater {
                        model: Audio.sinks

                        Rectangle {
                            id: sinkItem
                            required property var modelData
                            readonly property bool isDefault: modelData === Audio.sink
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: 9
                            color: isDefault ? Qt.alpha(Appearance.primaryContainer, 0.7) : (sinkMouse.containsMouse ? Appearance.pillHover : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 7

                                MaterialIcon {
                                    text: sinkItem.isDefault ? "radio_button_checked" : "radio_button_unchecked"
                                    filled: sinkItem.isDefault
                                    font.pixelSize: 15
                                    color: sinkItem.isDefault ? Appearance.primary : Appearance.textSecondary
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: sinkItem.modelData.description || sinkItem.modelData.name
                                    font.pixelSize: Appearance.fontSizeTiny
                                    color: sinkItem.isDefault ? Appearance.textOnPrimaryContainer : Appearance.textPrimary
                                }
                            }

                            MouseArea {
                                id: sinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Audio.setDefaultSink(sinkItem.modelData)
                            }
                        }
                    }
                }

                // Microphone Input Slider
                RowLayout {
                    visible: Audio.source !== null
                    Layout.fillWidth: true
                    spacing: 8

                    IconButton {
                        size: 28
                        iconSize: 18
                        icon: Audio.sourceMuted ? "mic_off" : "mic"
                        filled: !Audio.sourceMuted
                        color: Audio.sourceMuted ? Appearance.error : Appearance.secondary
                        onClicked: Audio.setSourceMuted(!Audio.sourceMuted)
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        value: Audio.sourceVolume
                        muted: Audio.sourceMuted
                        accentColor: Audio.sourceMuted ? Appearance.error : Appearance.secondary
                        onMoved: v => Audio.setSourceVolume(v)
                    }

                    StyledText {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: Audio.sourceMuted ? "Mute" : Math.round(Audio.sourceVolume * 100) + "%"
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: Font.DemiBold
                        color: Audio.sourceMuted ? Appearance.error : Appearance.textSecondary
                    }
                }

                // Display Brightness Slider (DDC / Backlight)
                RowLayout {
                    visible: Brightness.available
                    Layout.fillWidth: true
                    spacing: 8

                    MaterialIcon {
                        Layout.preferredWidth: 28
                        text: Brightness.brightness < 0.35 ? "brightness_low" : (Brightness.brightness < 0.72 ? "brightness_medium" : "brightness_high")
                        filled: true
                        font.pixelSize: 18
                        color: Appearance.tertiary
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        value: Brightness.brightness
                        accentColor: Appearance.tertiary
                        onMoved: v => Brightness.set(v)
                    }

                    StyledText {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(Brightness.brightness * 100) + "%"
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: Font.DemiBold
                        color: Appearance.textSecondary
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.ui
import qs.ui.components
import qs.ui.launcher

Scope {
    id: root

    property bool presenting: false
    property int appSelectedIndex: 0
    property int clipSelectedIndex: 0
    property string queryText: ""
    property string debouncedQuery: ""

    readonly property bool isOpen: ShellState.launcherOpen
    readonly property bool surfaceActive: presenting || closeTimer.running
    readonly property string activeTab: ShellState.launcherTab

    readonly property var targetScreen: Quickshell.screens.find(s => s.name === Compositor.focusedScreenName) ?? Quickshell.screens[0] ?? null
    readonly property real screenWidth: targetScreen ? targetScreen.width : 1920
    readonly property real screenHeight: targetScreen ? targetScreen.height : 1080

    // Detect inline math calculator query in Apps mode (starts with "=" or looks like arithmetic)
    readonly property string calcExpression: {
        if (activeTab !== "apps")
            return "";
        const trimmed = debouncedQuery.trim();
        if (trimmed.startsWith("="))
            return trimmed.slice(1).trim();
        if (/^[0-9(][0-9a-zA-Z_.\s+\-*/^%()]*[+\-*/^%][0-9a-zA-Z_.\s+\-*/^%()]*$/.test(trimmed))
            return trimmed;
        return "";
    }
    readonly property bool showCalcBanner: calcExpression.length > 0

    readonly property var appResults: activeTab === "apps" ? Apps.searchItems(debouncedQuery).slice(0, 40) : []
    readonly property var clipResults: {
        if (activeTab !== "clipboard")
            return [];
        const allEntries = Cliphist.entries;
        const q = debouncedQuery.trim();
        if (!q)
            return allEntries.slice(0, 60);
        const qLower = q.toLowerCase();
        const matchImgAlias = Pinyin.score("图片图像截图", q) > 0;
        const results = [];
        for (let i = 0; i < allEntries.length && results.length < 60; i++) {
            const entry = allEntries[i];
            if (entry.isImage) {
                const imgMeta = ("image screenshot " + entry.imageFormat + " " + entry.imageDims + " " + entry.imageSize).toLowerCase();
                if (matchImgAlias || imgMeta.includes(qLower))
                    results.push(entry);
            } else if (Pinyin.score(entry.cleanPreview, q) > 0) {
                results.push(entry);
            }
        }
        return results;
    }

    onCalcExpressionChanged: {
        if (calcExpression.length > 0)
            Calc.calculate(calcExpression);
    }

    onAppResultsChanged: {
        if (appSelectedIndex >= appResults.length)
            appSelectedIndex = 0;
    }

    onClipResultsChanged: {
        if (clipSelectedIndex >= clipResults.length)
            clipSelectedIndex = 0;
    }

    Connections {
        target: ShellState

        function onLauncherOpenChanged() {
            if (ShellState.launcherOpen) {
                closeTimer.stop();
                queryDebounce.stop();
                root.queryText = "";
                root.debouncedQuery = "";
                searchInput.text = "";
                root.appSelectedIndex = 0;
                root.clipSelectedIndex = 0;
                if (ShellState.launcherTab === "clipboard")
                    Cliphist.refresh();
                Qt.callLater(() => {
                    if (ShellState.launcherOpen) {
                        root.presenting = true;
                        searchInput.forceActiveFocus();
                    }
                });
            } else {
                queryDebounce.stop();
                root.presenting = false;
                closeTimer.restart();
            }
        }

        function onLauncherTabChanged() {
            root.appSelectedIndex = 0;
            root.clipSelectedIndex = 0;
            if (ShellState.launcherTab === "clipboard")
                Cliphist.refresh();
            if (ShellState.launcherOpen)
                Qt.callLater(() => searchInput.forceActiveFocus());
        }
    }

    Timer {
        id: closeTimer
        interval: Appearance.animFast + 30
    }

    Timer {
        id: queryDebounce
        interval: 12
        onTriggered: root.debouncedQuery = root.queryText
    }

    function cycleTab(step: int): void {
        const tabs = ["apps", "clipboard", "wallpapers"];
        const idx = tabs.indexOf(ShellState.launcherTab);
        const nextIdx = (idx + step + tabs.length) % tabs.length;
        ShellState.launcherTab = tabs[nextIdx];
    }

    function handleConfirm(): void {
        if (queryDebounce.running) {
            queryDebounce.stop();
            root.debouncedQuery = root.queryText;
        }
        if (activeTab === "apps") {
            if (showCalcBanner && Calc.result.length > 0 && appResults.length === 0) {
                Quickshell.clipboardText = Calc.result;
                ShellState.closeLauncher();
                return;
            }
            if (appSelectedIndex >= 0 && appSelectedIndex < appResults.length) {
                const target = appResults[appSelectedIndex];
                ShellState.closeLauncher();
                Apps.launchEntry(target.entry);
            } else if (showCalcBanner && Calc.result.length > 0) {
                Quickshell.clipboardText = Calc.result;
                ShellState.closeLauncher();
            }
        } else if (activeTab === "clipboard") {
            if (clipSelectedIndex >= 0 && clipSelectedIndex < clipResults.length) {
                const entry = clipResults[clipSelectedIndex];
                ShellState.closeLauncher();
                Cliphist.copy(entry.id);
            }
        } else if (activeTab === "wallpapers") {
            if (wallpaperLoader.item)
                wallpaperLoader.item.activateSelected();
        }
    }

    // Persistent pre-mapped layer window for 0-latency, 0-flash opening
    PanelWindow {
        id: window

        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "quickshell:launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        mask: Region {
            item: root.isOpen ? fullMask : emptyMask
        }

        BackgroundEffect.blurRegion: Region {
            item: root.surfaceActive ? modalBox : emptyMask
            radius: Appearance.popupRadius + 2
        }

        Item {
            id: emptyMask
            width: 0
            height: 0
        }

        Item {
            id: fullMask
            anchors.fill: parent
        }

        // Subtle Backdrop Scrim
        Rectangle {
            anchors.fill: parent
            visible: root.surfaceActive
            color: Qt.alpha("#000000", root.presenting ? 0.24 : 0.0)

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animFast
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.isOpen
                onClicked: ShellState.closeLauncher()
            }
        }

        Rectangle {
            id: modalBox

            readonly property real targetWidth: root.activeTab === "wallpapers" ? 780 : 616

            visible: root.surfaceActive
            width: targetWidth
            height: mainCol.implicitHeight + 32
            x: Math.round((root.screenWidth - width) / 2)
            y: root.presenting ? Math.round(root.screenHeight * 0.11) : Math.round(root.screenHeight * 0.11) - 12
            radius: Appearance.popupRadius + 2
            color: Appearance.popupBackground
            border.width: 1
            border.color: Appearance.popupBorder
            opacity: root.presenting ? 1.0 : 0.0
            scale: root.presenting ? 1.0 : 0.96
            transformOrigin: Item.Top
            clip: true

            Behavior on width {
                NumberAnimation {
                    duration: Appearance.animNormal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.standardCurve
                }
            }

            Behavior on y {
                NumberAnimation {
                    duration: Appearance.animNormal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.expressiveCurve
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animFast
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animNormal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.expressiveCurve
                }
            }

            // Swallow clicks inside modal so they don't dismiss via backdrop
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            // Top specular highlight rim
            Rectangle {
                z: 2
                anchors.top: parent.top
                anchors.topMargin: 1
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: parent.radius * 0.7
                anchors.rightMargin: parent.radius * 0.7
                height: 1
                color: Appearance.islandHighlight
            }

            ColumnLayout {
                id: mainCol
                z: 1
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 12

                // Unified Search Input + Mode Tabs Pill Bar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: 16
                    color: Appearance.popupCard
                    border.width: 1
                    border.color: Qt.alpha(Appearance.primary, 0.35)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 8
                        spacing: 10

                        MaterialIcon {
                            text: {
                                if (root.activeTab === "clipboard")
                                    return "content_paste";
                                if (root.activeTab === "wallpapers")
                                    return "wallpaper";
                                return root.showCalcBanner ? "calculate" : "search";
                            }
                            filled: true
                            font.pixelSize: 21
                            color: Appearance.primary
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: {
                                    if (root.activeTab === "clipboard")
                                        return "搜索剪贴板历史（支持中文与拼音）...";
                                    if (root.activeTab === "wallpapers")
                                        return "搜索壁纸文件名（支持中文与拼音首字母）...";
                                    return "搜索应用（支持中文 / 全拼 / 首字母 / 双拼，输入算式实时计算）...";
                                }
                                font.pixelSize: Appearance.fontSizeNormal
                                color: Appearance.textMuted
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Appearance.textPrimary
                                selectionColor: Appearance.primaryContainer
                                selectedTextColor: Appearance.textOnPrimaryContainer
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeMedium
                                clip: true

                                onTextChanged: {
                                    root.queryText = text;
                                    root.appSelectedIndex = 0;
                                    root.clipSelectedIndex = 0;
                                    if (text.length === 0) {
                                        queryDebounce.stop();
                                        root.debouncedQuery = "";
                                    } else {
                                        queryDebounce.restart();
                                    }
                                }

                                Keys.onEscapePressed: ShellState.closeLauncher()
                                Keys.onReturnPressed: root.handleConfirm()
                                Keys.onEnterPressed: root.handleConfirm()

                                Keys.onTabPressed: event => {
                                    root.cycleTab(1);
                                    event.accepted = true;
                                }
                                Keys.onBacktabPressed: event => {
                                    root.cycleTab(-1);
                                    event.accepted = true;
                                }

                                Keys.onDownPressed: event => {
                                    if (root.activeTab === "apps" && root.appResults.length > 0) {
                                        root.appSelectedIndex = (root.appSelectedIndex + 1) % root.appResults.length;
                                        appsList.positionViewAtIndex(root.appSelectedIndex, ListView.Contain);
                                    } else if (root.activeTab === "clipboard" && root.clipResults.length > 0) {
                                        root.clipSelectedIndex = (root.clipSelectedIndex + 1) % root.clipResults.length;
                                        clipList.positionViewAtIndex(root.clipSelectedIndex, ListView.Contain);
                                    } else if (root.activeTab === "wallpapers" && wallpaperLoader.item) {
                                        wallpaperLoader.item.moveSelection(0, 1);
                                    }
                                    event.accepted = true;
                                }

                                Keys.onUpPressed: event => {
                                    if (root.activeTab === "apps" && root.appResults.length > 0) {
                                        root.appSelectedIndex = (root.appSelectedIndex - 1 + root.appResults.length) % root.appResults.length;
                                        appsList.positionViewAtIndex(root.appSelectedIndex, ListView.Contain);
                                    } else if (root.activeTab === "clipboard" && root.clipResults.length > 0) {
                                        root.clipSelectedIndex = (root.clipSelectedIndex - 1 + root.clipResults.length) % root.clipResults.length;
                                        clipList.positionViewAtIndex(root.clipSelectedIndex, ListView.Contain);
                                    } else if (root.activeTab === "wallpapers" && wallpaperLoader.item) {
                                        wallpaperLoader.item.moveSelection(0, -1);
                                    }
                                    event.accepted = true;
                                }

                                Keys.onLeftPressed: event => {
                                    if (root.activeTab === "wallpapers" && text.length === 0 && wallpaperLoader.item) {
                                        wallpaperLoader.item.moveSelection(-1, 0);
                                        event.accepted = true;
                                    }
                                }

                                Keys.onRightPressed: event => {
                                    if (root.activeTab === "wallpapers" && text.length === 0 && wallpaperLoader.item) {
                                        wallpaperLoader.item.moveSelection(1, 0);
                                        event.accepted = true;
                                    }
                                }

                                Keys.onPressed: event => {
                                    if (event.modifiers & Qt.ControlModifier) {
                                        if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                                            if (root.activeTab === "apps" && root.appResults.length > 0) {
                                                root.appSelectedIndex = (root.appSelectedIndex + 1) % root.appResults.length;
                                                appsList.positionViewAtIndex(root.appSelectedIndex, ListView.Contain);
                                            } else if (root.activeTab === "clipboard" && root.clipResults.length > 0) {
                                                root.clipSelectedIndex = (root.clipSelectedIndex + 1) % root.clipResults.length;
                                                clipList.positionViewAtIndex(root.clipSelectedIndex, ListView.Contain);
                                            }
                                            event.accepted = true;
                                        } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                                            if (root.activeTab === "apps" && root.appResults.length > 0) {
                                                root.appSelectedIndex = (root.appSelectedIndex - 1 + root.appResults.length) % root.appResults.length;
                                                appsList.positionViewAtIndex(root.appSelectedIndex, ListView.Contain);
                                            } else if (root.activeTab === "clipboard" && root.clipResults.length > 0) {
                                                root.clipSelectedIndex = (root.clipSelectedIndex - 1 + root.clipResults.length) % root.clipResults.length;
                                                clipList.positionViewAtIndex(root.clipSelectedIndex, ListView.Contain);
                                            }
                                            event.accepted = true;
                                        }
                                    }
                                }
                            }
                        }

                        IconButton {
                            visible: searchInput.text.length > 0
                            size: 26
                            iconSize: 16
                            icon: "close"
                            color: Appearance.textSecondary
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                        }

                        // Mode Switcher Pills (Apps | Clipboard | Wallpapers)
                        Row {
                            spacing: 4

                            Repeater {
                                model: [
                                    { id: "apps", label: "应用", icon: "apps" },
                                    { id: "clipboard", label: "剪贴板", icon: "content_paste" },
                                    { id: "wallpapers", label: "壁纸", icon: "wallpaper" }
                                ]

                                Rectangle {
                                    id: tabPill
                                    required property var modelData
                                    readonly property bool isActive: root.activeTab === modelData.id

                                    implicitWidth: tabRow.implicitWidth + 14
                                    implicitHeight: 32
                                    radius: 11
                                    color: isActive ? Appearance.primaryContainer : (tabMouse.containsMouse ? Appearance.pillHover : Appearance.pillBackground)

                                    Row {
                                        id: tabRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        MaterialIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tabPill.modelData.icon
                                            filled: tabPill.isActive
                                            font.pixelSize: 15
                                            color: tabPill.isActive ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
                                        }

                                        StyledText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tabPill.modelData.label
                                            font.pixelSize: Appearance.fontSizeSmall
                                            font.weight: tabPill.isActive ? Font.DemiBold : Font.Medium
                                            color: tabPill.isActive ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
                                        }
                                    }

                                    MouseArea {
                                        id: tabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.launcherTab = tabPill.modelData.id
                                    }
                                }
                            }
                        }
                    }
                }

                // 1. Applications Mode View (Fixed steady height so modal/blurRegion never bounces while typing)
                Item {
                    visible: root.activeTab === "apps"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 396
                    implicitHeight: 396

                    // Inline Live qalc Calculator Result Card
                    Rectangle {
                        id: calcCard
                        readonly property bool shown: root.showCalcBanner && (Calc.result.length > 0 || Calc.busy)
                        visible: shown
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 54
                        radius: 14
                        color: Qt.alpha(Appearance.tertiaryContainer, 0.72)
                        border.width: 1
                        border.color: Qt.alpha(Appearance.tertiary, 0.45)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 10

                            MaterialIcon {
                                text: "function"
                                filled: true
                                font.pixelSize: 22
                                color: Appearance.tertiary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: Calc.busy ? "计算中..." : ("= " + Calc.result)
                                font.family: Appearance.numberFontFamily
                                font.pixelSize: 18
                                font.weight: Font.Bold
                                color: Appearance.textOnTertiaryContainer
                                elide: Text.ElideRight
                            }

                            ActionButton {
                                visible: Calc.result.length > 0
                                icon: "content_copy"
                                text: "复制"
                                onClicked: {
                                    Quickshell.clipboardText = Calc.result;
                                    ShellState.closeLauncher();
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: root.appResults.length === 0 && !calcCard.shown
                        anchors.top: calcCard.shown ? calcCard.bottom : parent.top
                        anchors.topMargin: calcCard.shown ? 8 : 0
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        radius: Appearance.cardRadius
                        color: Appearance.popupCard

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "search_off"
                                font.pixelSize: 30
                                color: Appearance.textMuted
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "未找到匹配的应用"
                                font.pixelSize: Appearance.fontSizeSmall
                                color: Appearance.textSecondary
                            }
                        }
                    }

                    ListView {
                        id: appsList
                        visible: root.appResults.length > 0
                        anchors.top: calcCard.shown ? calcCard.bottom : parent.top
                        anchors.topMargin: calcCard.shown ? 8 : 0
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: 4
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 260
                        model: ScriptModel {
                            values: root.appResults
                            objectProp: "id"
                        }

                        delegate: Rectangle {
                            id: appRow
                            required property var modelData
                            required property int index

                            readonly property bool isSelected: root.appSelectedIndex === index
                            readonly property string iconSrc: modelData.iconSource || ""
                            readonly property string subText: modelData.subText || ""

                            width: appsList.width
                            height: 52
                            radius: 14
                            color: isSelected ? Appearance.primaryContainer : (appMouse.containsMouse ? Appearance.popupCardHover : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 36
                                    Layout.minimumWidth: 36
                                    Layout.maximumWidth: 36
                                    Layout.preferredHeight: 36
                                    Layout.minimumHeight: 36
                                    Layout.maximumHeight: 36
                                    radius: 10
                                    color: appRow.isSelected ? Qt.alpha(Appearance.surfaceContainerLowest, 0.28) : Appearance.popupCard

                                    Image {
                                        id: appImg
                                        anchors.centerIn: parent
                                        width: 24
                                        height: 24
                                        sourceSize.width: 48
                                        sourceSize.height: 48
                                        smooth: true
                                        mipmap: false
                                        cache: true
                                        asynchronous: true
                                        source: appRow.iconSrc
                                        visible: appRow.iconSrc.length > 0 && status === Image.Ready
                                    }

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        visible: !appImg.visible
                                        text: appRow.modelData.fallbackIcon || "grid_view"
                                        font.pixelSize: 20
                                        color: appRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.primary
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    spacing: 1

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        maximumLineCount: 1
                                        text: appRow.modelData.name
                                        font.pixelSize: Appearance.fontSizeNormal + 1
                                        font.weight: appRow.isSelected ? Font.Bold : Font.DemiBold
                                        color: appRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.textPrimary
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        maximumLineCount: 1
                                        visible: appRow.subText.length > 0
                                        text: appRow.subText
                                        font.pixelSize: Appearance.fontSizeTiny
                                        color: appRow.isSelected ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.8) : Appearance.textSecondary
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: appRow.isSelected
                                    implicitWidth: enterHint.implicitWidth + 12
                                    implicitHeight: 22
                                    radius: 8
                                    color: Qt.alpha(Appearance.primary, 0.22)

                                    StyledText {
                                        id: enterHint
                                        anchors.centerIn: parent
                                        text: "启动 ↵"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Appearance.textOnPrimaryContainer
                                    }
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.appSelectedIndex = appRow.index
                                onClicked: {
                                    root.appSelectedIndex = appRow.index;
                                    root.handleConfirm();
                                }
                            }
                        }
                    }
                }

                // 2. Clipboard History Mode View (With real image thumbnail previews & centered action geometry)
                Item {
                    visible: root.activeTab === "clipboard"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 396
                    implicitHeight: 396

                    RowLayout {
                        id: clipHeader
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 26

                        StyledText {
                            text: "剪贴板记录 (" + root.clipResults.length + ")"
                            font.pixelSize: Appearance.fontSizeTiny
                            font.weight: Font.DemiBold
                            color: Appearance.textSecondary
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        ActionButton {
                            visible: Cliphist.entries.length > 0
                            icon: "delete_sweep"
                            text: "清空剪贴板"
                            onClicked: Cliphist.wipe()
                        }
                    }

                    Rectangle {
                        visible: root.clipResults.length === 0
                        anchors.top: clipHeader.bottom
                        anchors.topMargin: 8
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        radius: Appearance.cardRadius
                        color: Appearance.popupCard

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "content_paste_off"
                                font.pixelSize: 30
                                color: Appearance.textMuted
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "暂无匹配的剪贴板记录"
                                font.pixelSize: Appearance.fontSizeSmall
                                color: Appearance.textSecondary
                            }
                        }
                    }

                    ListView {
                        id: clipList
                        visible: root.clipResults.length > 0
                        anchors.top: clipHeader.bottom
                        anchors.topMargin: 8
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: 5
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 320
                        model: ScriptModel {
                            values: root.clipResults
                            objectProp: "id"
                        }

                        delegate: Rectangle {
                            id: clipRow
                            required property var modelData
                            required property int index

                            readonly property bool isSelected: root.clipSelectedIndex === index
                            readonly property bool isImageEntry: Boolean(modelData.isImage)
                            readonly property bool thumbReady: isImageEntry && Boolean(Cliphist.readyThumbs[modelData.id])
                            readonly property string imageSubtitle: {
                                if (!isImageEntry)
                                    return "";
                                const parts = [];
                                if (modelData.imageDims)
                                    parts.push(modelData.imageDims.replace("x", " × "));
                                if (modelData.imageSize)
                                    parts.push(modelData.imageSize);
                                return parts.length > 0 ? parts.join("  ·  ") : modelData.preview;
                            }

                            width: clipList.width
                            height: isImageEntry ? 84 : 44
                            radius: isImageEntry ? 14 : 12
                            color: isSelected ? Appearance.primaryContainer : ((clipMouse.containsMouse || deleteBtn.hovered) ? Appearance.popupCardHover : Appearance.popupCard)

                            MouseArea {
                                id: clipMouse
                                z: 0
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.clipSelectedIndex = clipRow.index
                                onClicked: {
                                    root.clipSelectedIndex = clipRow.index;
                                    root.handleConfirm();
                                }
                            }

                            RowLayout {
                                z: 1
                                anchors.fill: parent
                                anchors.leftMargin: clipRow.isImageEntry ? 9 : 12
                                anchors.rightMargin: 10
                                spacing: 11

                                // Image Thumbnail Frame (for image entries)
                                Rectangle {
                                    visible: clipRow.isImageEntry
                                    Layout.preferredWidth: 116
                                    Layout.minimumWidth: 116
                                    Layout.maximumWidth: 116
                                    Layout.preferredHeight: 66
                                    Layout.minimumHeight: 66
                                    Layout.maximumHeight: 66
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 10
                                    color: Appearance.surfaceContainerLowest
                                    border.width: 1
                                    border.color: clipRow.isSelected ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.22) : Qt.alpha(Appearance.outlineVariant, 0.35)

                                    ClippingRectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 9
                                        color: "transparent"

                                        Image {
                                            id: clipThumbImg
                                            anchors.fill: parent
                                            source: clipRow.thumbReady ? ("file://" + clipRow.modelData.thumbPath) : ""
                                            sourceSize.width: 232
                                            sourceSize.height: 132
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            asynchronous: true
                                            cache: false
                                            visible: status === Image.Ready
                                        }

                                        MaterialIcon {
                                            anchors.centerIn: parent
                                            visible: !clipThumbImg.visible
                                            text: "image"
                                            filled: true
                                            font.pixelSize: 22
                                            color: Appearance.textMuted
                                        }
                                    }
                                }

                                // Text Icon (for plain text entries)
                                MaterialIcon {
                                    visible: !clipRow.isImageEntry
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "notes"
                                    font.pixelSize: 18
                                    color: clipRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.primary
                                }

                                // Text / Image Metadata Content
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 3

                                    RowLayout {
                                        visible: clipRow.isImageEntry
                                        Layout.fillWidth: true
                                        spacing: 6

                                        StyledText {
                                            text: "图片剪贴板"
                                            font.pixelSize: Appearance.fontSizeSmall
                                            font.weight: Font.DemiBold
                                            color: clipRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.textPrimary
                                        }

                                        Rectangle {
                                            visible: (clipRow.modelData.imageFormat || "").length > 0
                                            implicitWidth: fmtText.implicitWidth + 10
                                            implicitHeight: 18
                                            radius: 6
                                            color: clipRow.isSelected ? Qt.alpha(Appearance.surfaceContainerLowest, 0.26) : Appearance.pillBackground

                                            StyledText {
                                                id: fmtText
                                                anchors.centerIn: parent
                                                text: clipRow.modelData.imageFormat || "IMG"
                                                font.family: Appearance.numberFontFamily
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: clipRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.primary
                                            }
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        maximumLineCount: 1
                                        text: clipRow.isImageEntry ? clipRow.imageSubtitle : (clipRow.modelData.cleanPreview || clipRow.modelData.preview)
                                        font.family: Appearance.numberFontFamily
                                        font.pixelSize: clipRow.isImageEntry ? Appearance.fontSizeTiny : Appearance.fontSizeSmall
                                        color: clipRow.isImageEntry
                                            ? (clipRow.isSelected ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.82) : Appearance.textSecondary)
                                            : (clipRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.textPrimary)
                                        elide: Text.ElideRight
                                    }
                                }

                                IconButton {
                                    id: deleteBtn
                                    size: 28
                                    iconSize: 16
                                    icon: "delete"
                                    color: clipRow.isSelected ? Appearance.textOnPrimaryContainer : Appearance.textMuted
                                    onClicked: Cliphist.remove(clipRow.modelData.id)
                                }
                            }
                        }
                    }
                }

                // 3. Visual Wallpaper & Matugen Scheme Picker View (Lazy-loaded ONLY when wallpapers tab is active)
                Loader {
                    id: wallpaperLoader
                    active: root.surfaceActive && root.activeTab === "wallpapers"
                    visible: root.activeTab === "wallpapers"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 408

                    sourceComponent: WallpaperPickerView {
                        searchQuery: root.debouncedQuery
                    }
                }
            }
        }
    }
}

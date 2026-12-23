import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    implicitWidth: 376
    implicitHeight: mainCol.implicitHeight + 28

    property int viewYear: Time.date.getFullYear()
    property int viewMonth: Time.date.getMonth()

    readonly property bool isCurrentMonth: viewYear === Time.date.getFullYear() && viewMonth === Time.date.getMonth()
    readonly property var weekdayHeaders: ["一", "二", "三", "四", "五", "六", "日"]

    readonly property var calendarCells: {
        const firstDay = new Date(viewYear, viewMonth, 1);
        // Convert JS Sunday=0..Saturday=6 into Monday=0..Sunday=6
        const leadCount = (firstDay.getDay() + 6) % 7;
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        const prevMonthDays = new Date(viewYear, viewMonth, 0).getDate();
        const todayY = Time.date.getFullYear();
        const todayM = Time.date.getMonth();
        const todayD = Time.date.getDate();

        const cells = [];
        for (let i = leadCount - 1; i >= 0; i--) {
            cells.push({
                day: prevMonthDays - i,
                inMonth: false,
                isToday: false,
                isWeekend: (cells.length % 7) >= 5
            });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            const idx = cells.length;
            cells.push({
                day: d,
                inMonth: true,
                isToday: viewYear === todayY && viewMonth === todayM && d === todayD,
                isWeekend: (idx % 7) >= 5
            });
        }
        let nextDay = 1;
        while (cells.length < 42) {
            const idx = cells.length;
            cells.push({
                day: nextDay++,
                inMonth: false,
                isToday: false,
                isWeekend: (idx % 7) >= 5
            });
        }
        return cells;
    }

    function stepMonth(delta: int): void {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }

    function resetToToday(): void {
        viewYear = Time.date.getFullYear();
        viewMonth = Time.date.getMonth();
    }

    function formatGiB(bytes: real): string {
        if (!Number.isFinite(bytes) || bytes <= 0)
            return "0.0";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1);
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        // 1. Privacy-Safe Encrypted Weather Card (Never exposes city/district names)
        Rectangle {
            visible: Weather.available
            Layout.fillWidth: true
            implicitHeight: Weather.configured ? weatherActiveRow.implicitHeight + 22 : weatherUnconfiguredRow.implicitHeight + 18
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            RowLayout {
                id: weatherActiveRow
                visible: Weather.configured
                anchors.fill: parent
                anchors.margins: 11
                spacing: 12

                Rectangle {
                    implicitWidth: 46
                    implicitHeight: 46
                    radius: 14
                    color: Qt.alpha(Appearance.tertiaryContainer, 0.72)

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: Weather.icon
                        filled: true
                        font.pixelSize: 26
                        color: Appearance.tertiary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        spacing: 8

                        StyledText {
                            text: Weather.hasData ? (Math.round(Weather.temperature) + "°C") : "--°C"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            color: Appearance.textPrimary
                        }

                        StyledText {
                            visible: Weather.hasData && Weather.description.length > 0
                            text: Weather.description
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Medium
                            color: Appearance.primary
                        }
                    }

                    StyledText {
                        text: Weather.hasData
                            ? ("体感 " + Math.round(Weather.feelsLike) + "° · 湿度 " + Math.round(Weather.humidity) + "% · 风速 " + Math.round(Weather.windSpeed) + " km/h")
                            : (Weather.loading ? "正在加密获取实时天气..." : (Weather.lastError || "点击右侧刷新天气"))
                        font.pixelSize: Appearance.fontSizeTiny
                        color: Appearance.textSecondary
                    }
                }

                IconButton {
                    size: 28
                    iconSize: 16
                    tonal: true
                    enabled: !Weather.loading
                    icon: "refresh"
                    onClicked: Weather.reload()
                }
            }

            RowLayout {
                id: weatherUnconfiguredRow
                visible: !Weather.configured
                anchors.fill: parent
                anchors.margins: 9
                spacing: 8

                MaterialIcon {
                    text: "encrypted"
                    filled: true
                    font.pixelSize: 18
                    color: Appearance.tertiary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "加密天气待配置（创建 secrets/weather-location.age 后自动激活）"
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textSecondary
                    wrapMode: Text.Wrap
                }
            }
        }

        // 2. Interactive Monthly Calendar Card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: calCol.implicitHeight + 22
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            ColumnLayout {
                id: calCol
                anchors.fill: parent
                anchors.margins: 11
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    StyledText {
                        text: root.viewYear + "年 " + (root.viewMonth + 1) + "月"
                        font.pixelSize: Appearance.fontSizeMedium
                        font.weight: Font.Bold
                        color: Appearance.textPrimary
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ActionButton {
                        visible: !root.isCurrentMonth
                        text: "今天"
                        onClicked: root.resetToToday()
                    }

                    IconButton {
                        size: 26
                        iconSize: 17
                        icon: "chevron_left"
                        onClicked: root.stepMonth(-1)
                    }

                    IconButton {
                        size: 26
                        iconSize: 17
                        icon: "chevron_right"
                        onClicked: root.stepMonth(1)
                    }
                }

                // Weekday headers
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2
                    rowSpacing: 2

                    Repeater {
                        model: root.weekdayHeaders

                        Item {
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: 20

                            StyledText {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: Appearance.fontSizeTiny
                                font.weight: Font.DemiBold
                                color: index >= 5 ? Appearance.tertiary : Appearance.textMuted
                            }
                        }
                    }

                    // 42 Day cells
                    Repeater {
                        model: root.calendarCells

                        Item {
                            id: cell
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: 28

                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: 14
                                color: cell.modelData.isToday ? Appearance.primary : "transparent"
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: String(cell.modelData.day)
                                font.family: Appearance.numberFontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: cell.modelData.isToday ? Font.Bold : Font.Normal
                                opacity: cell.modelData.inMonth ? 1.0 : 0.30
                                color: {
                                    if (cell.modelData.isToday)
                                        return Appearance.textOnPrimary;
                                    if (cell.modelData.isWeekend)
                                        return Appearance.tertiary;
                                    return Appearance.textPrimary;
                                }
                            }
                        }
                    }
                }
            }
        }

        // 3. Live System Telemetry Sparklines (CPU & Memory 60-sample curves)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // CPU Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: cpuCol.implicitHeight + 18
                radius: Appearance.cardRadius
                color: Appearance.popupCard

                ColumnLayout {
                    id: cpuCol
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        MaterialIcon {
                            text: "speed"
                            font.pixelSize: 15
                            color: Appearance.primary
                        }

                        StyledText {
                            text: "CPU"
                            font.pixelSize: Appearance.fontSizeTiny
                            font.weight: Font.DemiBold
                            color: Appearance.textSecondary
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: Math.round(Resources.cpuUsage * 100) + "%"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Bold
                            color: Resources.cpuUsage > 0.85 ? Appearance.error : Appearance.primary
                        }
                    }

                    SparklineChart {
                        Layout.fillWidth: true
                        implicitHeight: 42
                        values: Resources.cpuHistory
                        lineColor: Resources.cpuUsage > 0.85 ? Appearance.error : Appearance.primary
                    }
                }
            }

            // Memory Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: memCol.implicitHeight + 18
                radius: Appearance.cardRadius
                color: Appearance.popupCard

                ColumnLayout {
                    id: memCol
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        MaterialIcon {
                            text: "memory"
                            font.pixelSize: 15
                            color: Appearance.secondary
                        }

                        StyledText {
                            text: root.formatGiB(Resources.memoryUsed) + "/" + root.formatGiB(Resources.memoryTotal) + "G"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: 10
                            color: Appearance.textSecondary
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: Math.round(Resources.memoryUsedRatio * 100) + "%"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Bold
                            color: Resources.memoryUsedRatio > 0.88 ? Appearance.error : Appearance.secondary
                        }
                    }

                    SparklineChart {
                        Layout.fillWidth: true
                        implicitHeight: 42
                        values: Resources.memoryHistory
                        lineColor: Resources.memoryUsedRatio > 0.88 ? Appearance.error : Appearance.secondary
                    }
                }
            }
        }
    }
}

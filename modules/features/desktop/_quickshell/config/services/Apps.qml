pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.ui

Singleton {
    id: root

    readonly property var applications: DesktopEntries.applications
    readonly property bool available: true
    property string lastError: ""

    // Built-in bilingual Chinese semantic aliases for common desktop apps whose .desktop files may only have English names
    readonly property var semanticAliases: ({
            "kitty": "终端 命令行 控制台 shell",
            "firefox": "火狐 浏览器 网页 上网",
            "code": "编辑器 代码 开发 vscode",
            "codium": "编辑器 代码 开发",
            "nvim": "编辑器 代码 终端新维姆",
            "neovide": "编辑器 代码 新维姆",
            "thunar": "文件管理器 文件夹 资源管理器",
            "yazi": "鸭子 终端文件管理器 文件夹",
            "btop": "任务管理器 系统监控 资源监控 性能",
            "nvtop": "显卡监控 任务管理器",
            "obs": "录屏 直播 推流 录像 录音",
            "com.obsproject.studio": "录屏 直播 推流 录像",
            "ayugram": "电报 聊天 通讯 消息 telegram",
            "com.ayugram.desktop": "电报 聊天 通讯 消息 telegram",
            "teamspeak": "语音 开黑 聊天 通讯",
            "prismlauncher": "我的世界 启动器 游戏 minecraft mc",
            "org.prismlauncher.prismlauncher": "我的世界 启动器 游戏 minecraft mc",
            "steam": "游戏 蒸汽平台 商店",
            "pavucontrol": "音量 声音 音频 麦克风 混音器 设置",
            "org.pulseaudio.pavucontrol": "音量 声音 音频 麦克风 混音器 设置",
            "pwvucontrol": "音量 声音 音频 麦克风 混音器 设置",
            "nm-connection-editor": "网络 设置 无线 有线 以太网",
            "blueman-manager": "蓝牙 设置 设备",
            "fcitx": "输入法 拼音 中文 设置",
            "org.fcitx.fcitx5-config-qt": "输入法 拼音 小鹤双拼 雾凇 设置",
            "nwg-look": "外观 主题 图标 字体 设置",
            "imv": "看图 图片查看器 相册",
            "mpv": "视频播放器 电影 媒体",
            "swappy": "截图 标注 画板 编辑"
        })

    function extraKeywordsFor(entry): string {
        const idLower = (entry.id || "").toLowerCase().replace(/\.desktop$/, "");
        const nameLower = (entry.name || "").toLowerCase();
        let tags = semanticAliases[idLower] || "";
        for (const key of Object.keys(semanticAliases)) {
            if (idLower.includes(key) || nameLower.includes(key))
                tags += " " + semanticAliases[key];
        }
        return tags.trim();
    }

    readonly property var parsedUsage: {
        try {
            return props.usageJson ? JSON.parse(props.usageJson) : ({});
        } catch (e) {
            return ({});
        }
    }

    function launchCount(id: string): int {
        return Number(parsedUsage[id] ?? 0);
    }

    function recordLaunch(id: string): void {
        if (!id)
            return;
        const map = Object.assign({}, parsedUsage);
        map[id] = Number(map[id] ?? 0) + 1;
        props.usageJson = JSON.stringify(map);
    }

    function resolveIconOnce(entry, idStr: string, nameStr: string): string {
        if (entry && entry.icon) {
            const direct = Quickshell.iconPath(entry.icon, true);
            if (direct && direct.length > 0)
                return direct;
        }
        return AppIcons.iconSource(idStr || nameStr);
    }

    // Precomputed Pinyin + icon + metadata index rebuilt automatically whenever DesktopEntries or Pinyin dictionary updates
    readonly property var indexedApps: {
        const _rev = Pinyin.revision;
        const rawList = applications.values;
        const result = [];
        const seenIds = {};

        for (let idx = 0; idx < rawList.length; idx++) {
            const entry = rawList[idx];
            if (!entry || entry.noDisplay)
                continue;
            const extra = extraKeywordsFor(entry);
            const kwText = Array.from(entry.keywords ?? []).join(" ");
            const nameStr = entry.name || "";
            const genericStr = entry.genericName || "";
            const commentStr = entry.comment || "";
            const rawId = entry.id || (nameStr + "#" + idx);
            const uniqueId = seenIds[rawId] ? (rawId + "#" + idx) : rawId;
            seenIds[uniqueId] = true;
            const idClean = (entry.id || "").replace(/\.desktop$/i, "");

            result.push({
                id: uniqueId,
                appId: entry.id || "",
                entry: entry,
                name: nameStr,
                nameLower: nameStr.toLowerCase(),
                genericName: genericStr,
                comment: commentStr,
                subText: genericStr || commentStr || "",
                icon: entry.icon || "",
                iconSource: resolveIconOnce(entry, entry.id || "", nameStr),
                fallbackIcon: AppIcons.fallbackSymbol(entry.id || nameStr),
                idClean: idClean,
                idLower: idClean.toLowerCase(),
                metaLower: (genericStr + " " + commentStr + " " + kwText + " " + extra).toLowerCase(),
                nameTokens: Pinyin.ready ? Pinyin.tokenize(nameStr) : [],
                subTokens: Pinyin.ready ? Pinyin.tokenize(genericStr + " " + extra + " " + kwText) : []
            });
        }
        return result;
    }

    function scoreApp(item, qLower: string, usage: var): int {
        const freq = Number(usage[item.appId] ?? 0);
        if (!qLower)
            return 100 + Math.min(400, freq * 25);

        let best = 0;

        // 1. Direct literal & Pinyin match on primary Name
        const nameLower = item.nameLower;
        if (nameLower === qLower)
            best = Math.max(best, 1200);
        else if (nameLower.startsWith(qLower))
            best = Math.max(best, 1050);
        else if (nameLower.includes(qLower))
            best = Math.max(best, 840);

        if (best < 950 && item.nameTokens.length > 0) {
            const pyName = Pinyin.matchTokens(item.nameTokens, qLower);
            if (pyName > 0)
                best = Math.max(best, pyName + 160);
        }

        // 2. Desktop ID / executable match
        const idLower = item.idLower;
        if (idLower === qLower)
            best = Math.max(best, 1000);
        else if (idLower.startsWith(qLower))
            best = Math.max(best, 880);
        else if (idLower.includes(qLower))
            best = Math.max(best, 700);

        // 3. GenericName, Keywords, Comment & Chinese semantic aliases (literal + Pinyin)
        if (best < 750) {
            if (item.metaLower.includes(qLower))
                best = Math.max(best, 680);
            else if (item.subTokens.length > 0) {
                const pySub = Pinyin.matchTokens(item.subTokens, qLower);
                if (pySub > 0)
                    best = Math.max(best, Math.min(720, pySub - 80));
            }
        }

        if (best > 0 && freq > 0)
            best += Math.min(60, freq * 5);

        return best;
    }

    function searchItems(query: string): var {
        const qLower = (query || "").trim().toLowerCase();
        const usage = parsedUsage;
        const list = indexedApps;
        const matched = [];

        for (let i = 0; i < list.length; i++) {
            const item = list[i];
            const s = scoreApp(item, qLower, usage);
            if (s > 0) {
                matched.push({
                    item: item,
                    score: s
                });
            }
        }

        matched.sort((a, b) => b.score - a.score || a.item.name.localeCompare(b.item.name));
        return matched.map(x => x.item);
    }

    function search(query: string): var {
        return searchItems(query).map(item => item.entry);
    }

    function launchEntry(entry): bool {
        if (!entry) {
            lastError = "Application no longer exists";
            return false;
        }
        recordLaunch(entry.id);
        entry.execute();
        lastError = "";
        return true;
    }

    function launch(id: string): bool {
        const entry = applications.values.find(item => item.id === id);
        return launchEntry(entry);
    }

    PersistentProperties {
        id: props
        property string usageJson: "{}"
        reloadableId: "appsUsage"
    }

    IpcHandler {
        target: "apps"

        function search(query: string): string {
            return JSON.stringify(root.search(query).slice(0, 30).map(entry => ({
                    id: entry.id,
                    name: entry.name,
                    genericName: entry.genericName,
                    icon: entry.icon,
                    comment: entry.comment
                })));
        }

        function launch(id: string): bool {
            return root.launch(id);
        }
    }
}

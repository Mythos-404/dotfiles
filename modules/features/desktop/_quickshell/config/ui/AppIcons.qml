pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var classAliases: ({
            "kitty-dropterm": "kitty",
            "kitty-yazi": "yazi",
            "kitty-btop": "btop",
            "code-url-handler": "code",
            "code-oss": "vscode",
            "vscodium": "codium",
            "org.mozilla.firefox": "firefox",
            "ayugram-desktop": "com.ayugram.desktop",
            "teamspeak6-client": "teamspeak",
            "org.prismlauncher.prismlauncher": "org.prismlauncher.PrismLauncher"
        })

    function normalizeClass(appClass: string): string {
        if (!appClass)
            return "";
        const trimmed = appClass.trim();
        const lower = trimmed.toLowerCase();
        if (classAliases[lower])
            return classAliases[lower];
        if (lower.startsWith("kitty-"))
            return "kitty";
        if (lower.startsWith("steam_app_"))
            return "steam";
        return trimmed;
    }

    function findEntry(appClass: string): var {
        if (!appClass)
            return null;
        const norm = normalizeClass(appClass);
        return DesktopEntries.byId(norm)
            ?? DesktopEntries.byId(norm.toLowerCase())
            ?? DesktopEntries.heuristicLookup(norm)
            ?? DesktopEntries.heuristicLookup(appClass)
            ?? null;
    }

    function iconSource(appClass: string): string {
        if (!appClass)
            return "";
        const entry = findEntry(appClass);
        if (entry && entry.icon) {
            const p = Quickshell.iconPath(entry.icon, true);
            if (p && p.length > 0)
                return p;
        }
        const norm = normalizeClass(appClass);
        const candidates = [norm, norm.toLowerCase(), norm.split(".").pop() ?? ""];
        for (const candidate of candidates) {
            if (!candidate)
                continue;
            const p = Quickshell.iconPath(candidate, true);
            if (p && p.length > 0)
                return p;
        }
        return "";
    }

    function prettyName(appClass: string): string {
        if (!appClass)
            return "";
        const lower = appClass.toLowerCase();
        if (lower === "kitty-dropterm")
            return "Dropterm";
        if (lower === "kitty-yazi")
            return "Yazi";
        if (lower === "kitty-btop")
            return "Btop";
        const entry = findEntry(appClass);
        if (entry && entry.name)
            return entry.name;
        const tail = appClass.split(".").pop() ?? appClass;
        return tail.charAt(0).toUpperCase() + tail.slice(1);
    }

    function fallbackSymbol(appClass: string): string {
        const lower = (appClass || "").toLowerCase();
        if (lower.includes("kitty") || lower.includes("term") || lower.includes("alacritty") || lower.includes("foot"))
            return "terminal";
        if (lower.includes("firefox") || lower.includes("chrom") || lower.includes("brave") || lower.includes("zen"))
            return "language";
        if (lower.includes("code") || lower.includes("nvim") || lower.includes("neovide") || lower.includes("zed"))
            return "code";
        if (lower.includes("yazi") || lower.includes("thunar") || lower.includes("nautilus") || lower.includes("dolphin"))
            return "folder_open";
        if (lower.includes("btop") || lower.includes("monitor"))
            return "monitoring";
        if (lower.includes("ayugram") || lower.includes("telegram") || lower.includes("discord") || lower.includes("teamspeak") || lower.includes("qq") || lower.includes("wechat"))
            return "forum";
        if (lower.includes("steam") || lower.includes("prism") || lower.includes("cs2") || lower.includes("game"))
            return "sports_esports";
        if (lower.includes("obs") || lower.includes("mpv") || lower.includes("vlc"))
            return "smart_display";
        return "grid_view";
    }
}

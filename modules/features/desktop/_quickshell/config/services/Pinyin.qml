pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    property bool ready: false
    property int charCount: 0
    property int revision: 0
    property var charSyllables: ({})
    property var charFlypy: ({})

    // Standard Flypy (小鹤双拼) finals mapping
    readonly property var flypyFinals: ({
            "iu": "q",
            "ei": "w",
            "uan": "r",
            "van": "r",
            "ue": "t",
            "ve": "t",
            "un": "y",
            "vn": "y",
            "uo": "o",
            "ie": "p",
            "ong": "s",
            "iong": "s",
            "ai": "d",
            "en": "f",
            "eng": "g",
            "ang": "h",
            "an": "j",
            "uai": "k",
            "ing": "k",
            "uang": "l",
            "iang": "l",
            "ou": "z",
            "ia": "x",
            "ua": "x",
            "ao": "c",
            "ui": "v",
            "in": "b",
            "iao": "n",
            "ian": "m",
            "a": "a",
            "o": "o",
            "e": "e",
            "i": "i",
            "u": "u",
            "v": "v"
        })

    function toFlypy(syl: string): string {
        if (!syl)
            return "";
        if (syl.length === 1)
            return syl + syl;
        if (["ai", "ei", "ao", "ou", "an", "en", "er"].includes(syl))
            return syl;
        if (syl === "ang")
            return "ah";
        if (syl === "eng")
            return "eg";

        let ini = "";
        let fin = "";
        if (syl.startsWith("zh")) {
            ini = "v";
            fin = syl.slice(2);
        } else if (syl.startsWith("ch")) {
            ini = "i";
            fin = syl.slice(2);
        } else if (syl.startsWith("sh")) {
            ini = "u";
            fin = syl.slice(2);
        } else {
            ini = syl[0];
            fin = syl.slice(1);
        }

        const mappedFin = flypyFinals[fin];
        return mappedFin ? (ini + mappedFin) : "";
    }

    function parseDictionary(rawText: string): void {
        const sylMap = {};
        const fpMap = {};
        const lines = rawText.split("\n");
        let count = 0;
        let bodyStarted = false;

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!bodyStarted) {
                if (line.startsWith("..."))
                    bodyStarted = true;
                continue;
            }
            if (!line || line[0] === "#")
                continue;
            const t1 = line.indexOf("\t");
            if (t1 <= 0)
                continue;
            const ch = line.slice(0, t1);
            const t2 = line.indexOf("\t", t1 + 1);
            const py = (t2 > 0 ? line.slice(t1 + 1, t2) : line.slice(t1 + 1)).trim().toLowerCase();
            if (!py || !/^[a-z]+$/.test(py))
                continue;

            let list = sylMap[ch];
            if (!list) {
                list = [];
                sylMap[ch] = list;
                fpMap[ch] = [];
                count++;
            }
            if (list.length < 4 && !list.includes(py)) {
                list.push(py);
                const fp = toFlypy(py);
                if (fp && !fpMap[ch].includes(fp))
                    fpMap[ch].push(fp);
                if (py.includes("v")) {
                    const uVariant = py.replace(/v/g, "u");
                    if (!list.includes(uVariant))
                        list.push(uVariant);
                }
            }
        }

        charSyllables = sylMap;
        charFlypy = fpMap;
        charCount = count;
        ready = count > 0;
        revision++;
    }

    function tokenize(text: string): var {
        const tokens = [];
        if (!text)
            return tokens;
        const lower = text.toLowerCase();
        for (const ch of lower) {
            const syls = charSyllables[ch];
            if (syls) {
                tokens.push({
                    cjk: true,
                    py: syls,
                    fp: charFlypy[ch] ?? []
                });
            } else if ((ch >= "a" && ch <= "z") || (ch >= "0" && ch <= "9")) {
                tokens.push({
                    cjk: false,
                    ch: ch
                });
            }
        }
        return tokens;
    }

    function matchTokensFrom(tokens: var, startIdx: int, q: string): bool {
        const qLen = q.length;
        const tLen = tokens.length;
        const visited = {};

        function dfs(tIdx, qIdx) {
            if (qIdx >= qLen)
                return true;
            if (tIdx >= tLen)
                return false;
            const key = tIdx * 128 + qIdx;
            if (visited[key])
                return false;
            visited[key] = true;

            const tok = tokens[tIdx];
            if (!tok.cjk) {
                return tok.ch === q[qIdx] ? dfs(tIdx + 1, qIdx + 1) : false;
            }

            const rem = qLen - qIdx;
            const pyList = tok.py;

            // 1. Initial-letter match (首字母简拼)
            let triedInitials = "";
            for (let i = 0; i < pyList.length; i++) {
                const ini = pyList[i][0];
                if (ini === q[qIdx] && !triedInitials.includes(ini)) {
                    triedInitials += ini;
                    if (dfs(tIdx + 1, qIdx + 1))
                        return true;
                }
            }

            // 2. Full Pinyin syllable match (全拼 / 末尾音节前缀)
            for (let i = 0; i < pyList.length; i++) {
                const syl = pyList[i];
                if (rem <= syl.length) {
                    if (syl.startsWith(q.slice(qIdx)))
                        return true;
                } else if (q.startsWith(syl, qIdx)) {
                    if (dfs(tIdx + 1, qIdx + syl.length))
                        return true;
                }
            }

            // 3. Flypy double-pinyin 2-char syllable match (小鹤双拼)
            if (rem >= 2) {
                const fpList = tok.fp;
                for (let i = 0; i < fpList.length; i++) {
                    if (q.startsWith(fpList[i], qIdx) && dfs(tIdx + 1, qIdx + 2))
                        return true;
                }
            }

            return false;
        }

        return dfs(startIdx, 0);
    }

    // Returns match score > 0 if query matches text (literal, substring, full pinyin, initials, or Flypy), else 0
    function score(text: string, rawQuery: string): int {
        if (!text || !rawQuery)
            return 0;
        const q = rawQuery.trim().toLowerCase();
        if (!q)
            return 1;
        const lower = text.toLowerCase();

        if (lower === q)
            return 1000;
        if (lower.startsWith(q))
            return 880;
        const subIdx = lower.indexOf(q);
        if (subIdx > 0) {
            const prev = lower[subIdx - 1];
            if (prev === " " || prev === "-" || prev === "_" || prev === ".")
                return 760;
            return 640;
        }

        if (!ready)
            return 0;

        const qClean = q.replace(/\s+/g, "");
        if (!qClean || !/^[a-z0-9]+$/.test(qClean))
            return 0;

        const tokens = tokenize(text);
        if (tokens.length === 0 || !tokens.some(t => t.cjk))
            return 0;

        return matchTokens(tokens, qClean);
    }

    function tokenStartsWithChar(tok: var, ch: string): bool {
        if (!tok.cjk)
            return tok.ch === ch;
        const pyList = tok.py;
        for (let i = 0; i < pyList.length; i++) {
            if (pyList[i][0] === ch)
                return true;
        }
        const fpList = tok.fp;
        for (let i = 0; i < fpList.length; i++) {
            if (fpList[i][0] === ch)
                return true;
        }
        return false;
    }

    function matchTokens(tokens: var, rawQuery: string): int {
        if (!tokens || tokens.length === 0 || !rawQuery)
            return 0;
        const qClean = rawQuery.trim().toLowerCase().replace(/\s+/g, "");
        if (!qClean)
            return 1;
        if (!/^[a-z0-9]+$/.test(qClean))
            return 0;
        const firstChar = qClean[0];
        for (let start = 0; start < tokens.length; start++) {
            if (!tokenStartsWithChar(tokens[start], firstChar))
                continue;
            if (matchTokensFrom(tokens, start, qClean))
                return start === 0 ? 820 : 580;
        }
        return 0;
    }

    FileView {
        id: dictView
        path: Config.pinyinDictFile
        preload: true
        printErrors: false

        onLoaded: root.parseDictionary(text())
    }

    IpcHandler {
        target: "pinyin"

        function status(): string {
            return JSON.stringify({
                ready: root.ready,
                characters: root.charCount,
                dictPath: Config.pinyinDictFile
            });
        }

        function test(text: string, query: string): int {
            return root.score(text, query);
        }
    }
}

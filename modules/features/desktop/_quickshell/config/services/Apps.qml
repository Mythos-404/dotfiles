pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var applications: DesktopEntries.applications
    readonly property bool available: true
    property string lastError: ""

    function search(query: string): var {
        const needle = query.trim().toLocaleLowerCase();
        return applications.values.map(entry => {
            const name = entry.name.toLocaleLowerCase();
            const text = [entry.name, entry.genericName, entry.comment].concat(Array.from(entry.keywords ?? [])).join(" ").toLocaleLowerCase();
            return {
                entry: entry,
                score: !needle ? 0 : name === needle ? 3 : name.startsWith(needle) ? 2 : text.includes(needle) ? 1 : -1
            };
        }).filter(item => item.score >= 0).sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name)).map(item => item.entry);
    }

    function launch(id: string): bool {
        const entry = applications.values.find(item => item.id === id);
        if (!entry) {
            lastError = "Application no longer exists";
            return false;
        }
        entry.execute();
        lastError = "";
        return true;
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

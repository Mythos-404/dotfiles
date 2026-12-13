import QtQuick
import Quickshell
import qs.ui.bar

Scope {
    Variants {
        model: Quickshell.screens

        BarWindow {
            required property var modelData

            screen: modelData
        }
    }
}

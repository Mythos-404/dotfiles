import QtQuick
import Quickshell
import qs.core
import qs.services

Scope {
    Component.onCompleted: {
        Hypr;
        Time;
        Audio;
        Brightness;
        Network;
        Bluetooth;
        Resources;
        Players;
        Notifs;
        Tray;
        Apps;
        Calc;
        Cliphist;
        Wallpapers;
        Theme;
        Session;
        Osd;
        GameMode;
        IdleInhibitor;

        if (Config.weatherEnabled)
            Weather;
        if (Config.updatesEnabled && Config.updateCommand.length > 0)
            Updates;
    }
}

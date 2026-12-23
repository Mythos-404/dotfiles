import QtQuick
import Quickshell
import qs.core
import qs.services

Scope {
    Component.onCompleted: {
        Hypr;
        Compositor;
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
        Pinyin;
        Calc;
        Cliphist;
        Wallpapers;
        Theme;
        Session;
        Lock;
        Osd;
        GameMode;
        IdleInhibitor;

        if (Config.weatherEnabled)
            Weather;
        if (Config.updatesEnabled && Config.updateCommand.length > 0)
            Updates;
    }
}

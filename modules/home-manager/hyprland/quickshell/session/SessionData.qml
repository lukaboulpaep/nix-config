import QtQuick
import Quickshell
import Quickshell.Io
import "SessionState.js" as State

Scope {
    id: data
    required property string modePath
    required property string wallpaperPath
    property string layoutPath: ""
    property string configDirectory: "/etc/desktop-session"

    readonly property var tokens: parse(tokenFile.text(), {
        defaultMode: "light",
        palettes: {}
    })
    readonly property var profile: parse(profileFile.text(), {})
    readonly property var layouts: parse(layoutFile.text(), [])
    readonly property var shown: State.resolve({
        mode: modeFile.text(),
        wallpaper: wallpaperFile.text(),
        layout: data.layoutPath ? savedLayoutFile.text() : ""
    }, layouts, tokens.defaultMode)
    readonly property var palette: tokens.palettes[shown.mode] ?? {}
    readonly property string fontFamily: font.status === FontLoader.Ready ? font.name : (tokens.fonts?.ui ?? "sans-serif")

    function parse(text, fallback) {
        try {
            return JSON.parse(text);
        } catch (_) {
            return fallback;
        }
    }

    FontLoader {
        id: font
        source: "file:///etc/nixos/assets/fonts/Onest.ttf"
    }

    component SessionFile: FileView {
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    SessionFile {
        id: tokenFile
        path: data.configDirectory + "/tokens.json"
    }
    SessionFile {
        id: profileFile
        path: data.configDirectory + "/profile.json"
    }
    SessionFile {
        id: layoutFile
        path: data.configDirectory + "/layouts.json"
    }
    SessionFile {
        id: modeFile
        path: data.modePath
    }
    SessionFile {
        id: wallpaperFile
        path: data.wallpaperPath
    }
    SessionFile {
        id: savedLayoutFile
        path: data.layoutPath
    }
}

import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: service
    readonly property var configured: {
        try {
            return JSON.parse(configFile.text());
        } catch (_) {
            return [];
        }
    }
    property string configPath: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/desktop-keyboard/layouts.json"
    property bool remember: true
    readonly property string defaultKey: configured.length > 0 ? layoutKey(configured[0].layout, configured[0].variant) : ""
    readonly property string stateDirectory: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/desktop-keyboard"
    property var devicesLayouts: []
    readonly property var layouts: devicesLayouts.map(entry => Object.assign({
                name: configured.find(other => layoutKey(other.layout, other.variant) === entry.key)?.name ?? entry.label
            }, entry))
    property int activeIndex: -1
    property string keymap: ""
    property string savedKey: ""
    readonly property var active: layouts[activeIndex] ?? null

    function layoutKey(layout, variant) {
        return variant ? layout + "(" + variant + ")" : layout;
    }
    function select(index) {
        if (index < 0 || index >= layouts.length)
            return;
        switcher.command = ["hyprctl", "switchxkblayout", "all", String(index)];
        switcher.running = true;
    }
    function next() {
        if (layouts.length > 0)
            select((activeIndex + 1) % layouts.length);
    }
    function selectDefault() {
        select(layouts.findIndex(entry => entry.key === defaultKey));
    }
    function refresh() {
        devices.running = true;
    }
    function save(key) {
        if (!remember || key === savedKey || writer.running)
            return;
        savedKey = key;
        writer.command = ["sh", "-c", 'set -eu; mkdir -p "$1"; temporary=$(mktemp "$1/.layout.XXXXXX"); ' + 'trap \'rm -f "$temporary"\' EXIT; printf "%s\\n" "$2" > "$temporary"; mv "$temporary" "$1/layout"', "keyboard-save", stateDirectory, key];
        writer.running = true;
    }

    Component.onCompleted: refresh()

    FileView {
        id: configFile
        path: service.configPath
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let keyboards;
                try {
                    keyboards = JSON.parse(text).keyboards;
                } catch (_) {
                    return;
                }
                const main = keyboards.find(keyboard => keyboard.main) ?? keyboards[0];
                if (!main)
                    return;
                const variants = main.variant.split(",");
                service.devicesLayouts = main.layout.split(",").map((layout, index) => ({
                            layout: layout,
                            variant: variants[index] ?? "",
                            key: service.layoutKey(layout, variants[index] ?? ""),
                            label: layout.toUpperCase()
                        }));
                service.activeIndex = main.active_layout_index;
                service.keymap = main.active_keymap;
                if (service.active)
                    service.save(service.active.key);
            }
        }
    }

    Process {
        id: switcher
        onExited: service.refresh()
    }

    Process {
        id: writer
        onExited: exitCode => {
            if (exitCode !== 0)
                service.savedKey = "";
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout" || event.name === "configreloaded")
                service.refresh();
            else if (event.name === "monitorremoved" && !/^(eDP|LVDS|DSI)/.test(event.data))
                service.selectDefault();
        }
    }
}

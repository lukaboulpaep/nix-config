pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth

import ".." as BarComponents
import "../fingerprint" as Fingerprint

PanelWindow {
    id: menu
    required property var theme
    property bool opened: false
    property int switchDirection: 0
    property alias switching: scene.switching
    property alias held: scene.held
    property var handoffFrom: null
    readonly property Item card: null
    property string page: ""
    property string action: ""
    property string errorMessage: ""
    property bool lockerAvailable: false
    readonly property var adapter: Bluetooth.defaultAdapter
    // Gramercy is not distributed in Pond's repo. Use the system serif until
    // the user's chosen, licensed serif is supplied.
    readonly property string titleFontFamily: "serif"
    readonly property var actions: [
        {
            name: "Lock screen",
            action: "lock",
            icon: "lock",
            color: "#FFE51D",
            control: "#632B0F"
        },
        {
            name: "Sleep",
            action: "suspend",
            icon: "sleep",
            color: "#E99FFF",
            control: "#681D4F"
        },
        {
            name: "Restart",
            action: "reboot",
            icon: "restart",
            color: "#CEF058",
            control: "#1B322D"
        },
        {
            name: "Power off",
            action: "poweroff",
            icon: "power",
            color: "#FE6146",
            control: "#632B0F"
        }
    ]
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    mask: BarComponents.BarMenuMask {
        menuWindow: menu
        barBottom: menu.theme.barMargin + menu.theme.barHeight
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: opened || scene.visible

    function openOn(targetScreen) {
        screen = targetScreen;
        page = "";
        action = "";
        errorMessage = "";
        opened = true;
    }
    function back() {
        if (page === "")
            opened = false;
        else {
            page = "";
            errorMessage = "";
        }
    }
    function requestAction(value) {
        if (sessionProcess.running)
            return;
        action = value;
        errorMessage = "";
        page = "session";
        if (value === "lock" && lockerAvailable)
            runAction();
    }
    function runAction() {
        if (sessionProcess.running)
            return;
        if (action === "lock") {
            if (!lockerAvailable)
                return;
            sessionProcess.command = ["desktop-lock"];
        } else if (["suspend", "reboot", "poweroff"].includes(action)) {
            sessionProcess.command = ["systemctl", action];
        } else
            return;
        sessionProcess.running = true;
        opened = false;
    }
    onOpenedChanged: {
        if (opened) {
            scene.forceActiveFocus();
            if (!lockerCheck.running)
                lockerCheck.running = true;
            fingerprints.refresh();
        } else {
            fingerprints.cancel();
        }
    }
    Process {
        id: lockerCheck
        command: ["sh", "-c", "command -v desktop-lock >/dev/null"]
        onExited: code => {
            menu.lockerAvailable = code === 0;
        }
    }
    Process {
        id: sessionProcess
        stderr: StdioCollector {
            id: sessionError
        }
        onExited: code => {
            if (code !== 0) {
                menu.errorMessage = sessionError.text.trim() || "The action could not be completed.";
                menu.page = "session";
                menu.opened = true;
            }
        }
    }
    Fingerprint.FingerprintService {
        id: fingerprints
    }
    FileView {
        id: hostnameFile
        path: "/proc/sys/kernel/hostname"
        blockLoading: true
    }
    FileView {
        id: kernelFile
        path: "/proc/sys/kernel/osrelease"
        blockLoading: true
    }
    FileView {
        id: osFile
        path: "/etc/os-release"
        blockLoading: true
    }
    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        blockLoading: true
    }

    BarComponents.BarMenuScene {
        id: scene
        opened: menu.opened
        Keys.onEscapePressed: menu.back()
        Rectangle {
            anchors.fill: parent
            color: "#101010"
            opacity: 0.7
        }
        MouseArea {
            anchors.fill: parent
            onClicked: menu.opened = false
        }

        Loader {
            id: content
            anchors.centerIn: parent
            active: menu.visible
            sourceComponent: ({
                    appearance: appearancePage,
                    bluetooth: bluetoothPage,
                    fingerprints: fingerprintPage,
                    information: informationPage,
                    session: sessionPage
                })[menu.page] || homePage
            scale: Math.min(1, (menu.width - 48) / Math.max(1, width + (menu.page === "" ? 120 : 0)), (menu.height - 48) / Math.max(1, height))
        }
    }

    component BodyText: Text {
        color: "#B8B8B8"
        font {
            family: menu.theme.fontFamily
            pixelSize: 13
        }
        wrapMode: Text.WordWrap
    }
    component Page: PageFrame {
        fontFamily: menu.theme.fontFamily
        titleFontFamily: menu.titleFontFamily
        onBack: menu.back()
    }
    component ActionButton: SettingsButton {
        fontFamily: menu.theme.fontFamily
    }

    Component {
        id: homePage
        Item {
            implicitWidth: 422
            implicitHeight: 336
            Repeater {
                model: [
                    {
                        label: "Appearance",
                        page: "appearance"
                    },
                    {
                        label: "Bluetooth",
                        page: "bluetooth"
                    },
                    {
                        label: "Fingerprints",
                        page: "fingerprints"
                    },
                    {
                        label: "Information",
                        page: "information"
                    }
                ].filter(tile => tile.page !== "fingerprints" || fingerprints.available)
                MenuTile {
                    required property var modelData
                    required property int index
                    x: (index % 2) * 172
                    y: Math.floor(index / 2) * 172
                    width: 164
                    height: 164
                    text: modelData.label
                    iconSource: "icons/" + modelData.page + ".svg"
                    titleFontFamily: menu.titleFontFamily
                    revealDelay: index * 28
                    onClicked: menu.page = modelData.page
                }
            }
            Repeater {
                model: menu.actions
                MenuTile {
                    required property var modelData
                    required property int index
                    x: 344
                    y: index * 86
                    width: 78
                    height: 78
                    sessionAction: true
                    text: modelData.name
                    iconSource: "icons/" + modelData.icon + ".svg"
                    titleFontFamily: menu.titleFontFamily
                    hoverColor: modelData.color
                    controlColor: modelData.control
                    revealDelay: (index + 4) * 28
                    onClicked: menu.requestAction(modelData.action)
                }
            }
        }
    }

    Component {
        id: appearancePage
        Page {
            title: "Appearance"
            implicitWidth: 640
            BodyText {
                width: parent.width
                text: "Choose your theme and wallpaper. Each design has a light and dark version."
            }
            Row {
                id: themeChoices
                width: parent.width
                spacing: 12
                Repeater {
                    model: ["light", "dark"]
                    WallpaperCard {
                        id: themeChoice
                        required property string modelData
                        width: (themeChoices.width - themeChoices.spacing) / 2
                        height: 130
                        fontFamily: menu.theme.fontFamily
                        label: modelData === "light" ? "Light" : "Dark"
                        selected: menu.theme.mode === modelData
                        previewSource: menu.theme.wallpaperUrl(menu.theme.wallpaperId, modelData)
                        Accessible.name: "Use " + modelData + " theme"
                        Accessible.description: "Change desktop color theme"
                        onClicked: menu.theme.apply(modelData)
                    }
                }
            }
            BodyText {
                text: "Wallpaper"
                color: "#F8F9F9"
            }
            Grid {
                id: wallpaperChoices
                width: parent.width
                columns: 3
                spacing: 12
                Repeater {
                    model: menu.theme.wallpapers
                    WallpaperCard {
                        required property var modelData
                        width: (wallpaperChoices.width - 2 * wallpaperChoices.spacing) / 3
                        fontFamily: menu.theme.fontFamily
                        label: modelData.name
                        selected: menu.theme.wallpaperId === modelData.id
                        previewSource: menu.theme.wallpaperUrl(modelData.id, menu.theme.mode)
                        enabled: !menu.theme.wallpaperSaving
                        onClicked: menu.theme.selectWallpaper(modelData.id)
                    }
                }
            }
            BodyText {
                width: parent.width
                visible: menu.theme.wallpaperError.length > 0
                text: menu.theme.wallpaperError
                color: "#EBA095"
            }
        }
    }

    Component {
        id: bluetoothPage
        Page {
            title: "Bluetooth"
            Row {
                spacing: 12
                ActionButton {
                    text: menu.adapter?.enabled ? "Turn off" : "Turn on"
                    enabled: menu.adapter !== null
                    onClicked: menu.adapter.enabled = !menu.adapter.enabled
                }
                ActionButton {
                    text: "Pair a device…"
                    enabled: menu.adapter?.enabled ?? false
                    onClicked: {
                        Quickshell.execDetached(["blueman-manager"]);
                        menu.opened = false;
                    }
                }
            }
            BodyText {
                width: parent.width
                text: !menu.adapter ? "No Bluetooth adapter is available." : !menu.adapter.enabled ? "Bluetooth is off." : "Connect a saved device, or pair a new one."
            }
            Flickable {
                width: parent.width
                height: Math.min(224, deviceList.implicitHeight)
                contentHeight: deviceList.implicitHeight
                clip: true
                Column {
                    id: deviceList
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: menu.adapter?.devices.values.filter(device => device.paired) ?? []
                        ActionButton {
                            required property var modelData
                            width: deviceList.width
                            text: modelData.name + "  ·  " + (modelData.connected ? "Disconnect" : "Connect")
                            enabled: menu.adapter?.enabled ?? false
                            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                        }
                    }
                }
            }
        }
    }

    Component {
        id: fingerprintPage
        Page {
            id: fingerprintPanel
            property string selected: ""
            property string reenrolling: ""
            readonly property var result: fingerprints.result
            function label(finger) {
                return finger.replace(/-/g, " ").replace(/^./, letter => letter.toUpperCase());
            }
            function resultText() {
                if (!result)
                    return "";
                if (!result.ok)
                    return result.error;
                if (result.kind === "enroll")
                    return label(result.finger) + " added.";
                if (result.kind === "delete")
                    return label(result.finger) + " removed.";
                if (result.kind === "verify")
                    return result.finger ? "Recognised your " + label(result.finger).toLowerCase() + "." : "Fingerprint recognised.";
                return "";
            }
            title: "Fingerprints"
            implicitWidth: 560
            onResultChanged: {
                if (result?.kind === "delete" && result.ok && result.finger === reenrolling) {
                    reenrolling = "";
                    fingerprints.enroll(result.finger);
                } else if (result) {
                    reenrolling = "";
                }
            }
            BodyText {
                width: parent.width
                text: fingerprints.fingers.length > 0 ? "Choose a finger to add it, or an enrolled one to change it. Enrolled fingers unlock the screen and approve admin prompts." : "Choose a finger to add it. You’ll touch the sensor several times."
            }
            Fingerprint.HandDiagram {
                anchors.horizontalCenter: parent.horizontalCenter
                enrolled: fingerprints.fingers
                selected: fingerprintPanel.selected
                active: fingerprints.operation === "enroll" ? fingerprints.finger : ""
                enabled: !fingerprints.busy
                accent: "#D6B48C"
                onFingerClicked: finger => {
                    fingerprints.clearResult();
                    if (fingerprints.fingers.includes(finger)) {
                        fingerprintPanel.selected = fingerprintPanel.selected === finger ? "" : finger;
                    } else {
                        fingerprintPanel.selected = "";
                        fingerprints.enroll(finger);
                    }
                }
            }
            Row {
                visible: fingerprints.operation === "enroll" || fingerprints.operation === "verify"
                width: parent.width
                spacing: 16
                Fingerprint.ProgressRing {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 56
                    height: 56
                    value: fingerprints.stages > 0 ? fingerprints.stage / fingerprints.stages : 0
                    visible: fingerprints.operation === "enroll"
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 180
                    spacing: 4
                    BodyText {
                        text: fingerprints.operation === "enroll" ? "Adding your " + fingerprintPanel.label(fingerprints.finger).toLowerCase() : "Testing your fingerprint"
                        color: "#F8F9F9"
                    }
                    BodyText {
                        width: parent.width
                        text: fingerprints.message
                    }
                }
                ActionButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Cancel"
                    onClicked: fingerprints.cancel()
                }
            }
            Row {
                visible: fingerprintPanel.selected !== "" && !fingerprints.busy
                spacing: 10
                BodyText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: fingerprintPanel.label(fingerprintPanel.selected)
                    color: "#F8F9F9"
                }
                ActionButton {
                    text: "Re-enroll"
                    onClicked: {
                        fingerprintPanel.reenrolling = fingerprintPanel.selected;
                        fingerprintPanel.selected = "";
                        fingerprints.remove(fingerprintPanel.reenrolling);
                    }
                }
                ActionButton {
                    text: "Delete"
                    onClicked: {
                        fingerprints.remove(fingerprintPanel.selected);
                        fingerprintPanel.selected = "";
                    }
                }
            }
            BodyText {
                width: parent.width
                visible: text !== "" && !fingerprints.busy
                text: fingerprintPanel.resultText()
                color: fingerprintPanel.result?.ok ? "#D6B48C" : "#FE6146"
            }
            ActionButton {
                text: "Test fingerprint"
                visible: fingerprints.fingers.length > 0
                enabled: !fingerprints.busy
                onClicked: {
                    fingerprintPanel.selected = "";
                    fingerprints.verify();
                }
            }
        }
    }

    Component {
        id: informationPage
        Page {
            title: "Information"
            Repeater {
                model: [["Computer", hostnameFile.text().trim()], ["Operating system", (osFile.text().split("\n").find(line => line.startsWith("PRETTY_NAME=")) || "PRETTY_NAME=Linux").slice(12).replace(/^"|"$/g, "")], ["Kernel", kernelFile.text().trim()], ["Memory", Math.round(Number((memoryFile.text().match(/MemTotal:\s+(\d+)/) || [0, 0])[1]) / 1048576) + " GiB"], ["Display", menu.screen ? menu.screen.name + " · " + menu.screen.width + " × " + menu.screen.height + " logical pixels" : "—"]]
                Column {
                    id: infoRow
                    required property var modelData
                    width: parent.width
                    spacing: 5
                    BodyText {
                        text: infoRow.modelData[0]
                    }
                    BodyText {
                        width: parent.width
                        text: infoRow.modelData[1]
                        color: "#F8F9F9"
                    }
                }
            }
        }
    }

    Component {
        id: sessionPage
        Page {
            id: sessionPanel
            readonly property var selected: menu.actions.find(item => item.action === menu.action)
            title: selected?.name ?? "Session"
            BodyText {
                width: parent.width
                text: menu.errorMessage || (menu.action === "lock" && !menu.lockerAvailable ? "Screen locking is not available yet." : menu.action === "suspend" ? "Put this computer to sleep?" : "Save your work before continuing.")
            }
            Row {
                spacing: 10
                ActionButton {
                    text: "Cancel"
                    onClicked: menu.back()
                }
                ActionButton {
                    text: sessionPanel.selected?.name ?? "Continue"
                    fillColor: sessionPanel.selected?.color ?? "#383838"
                    textColor: "#1D1D1D"
                    enabled: !sessionProcess.running && (menu.action !== "lock" || menu.lockerAvailable)
                    onClicked: menu.runAction()
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Greetd
import "keyboard" as Keyboard
import "session"

ShellRoot {
    id: root
    readonly property string stateDirectory: "/var/lib/desktop-greeter"
    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""
    property string pendingPassword: ""
    property bool busy: false
    property string error: ""
    property int rejections: 0
    property bool layoutRestored: false
    property bool leaving: false

    function submit(password) {
        if (busy)
            return;
        busy = true;
        error = "";
        pendingPassword = password;
        if (Greetd.state === GreetdState.Inactive)
            Greetd.createSession(session.profile.user);
        else
            Greetd.cancelSession();
    }
    function reject(message) {
        busy = false;
        pendingPassword = "";
        error = message;
        rejections++;
    }

    SessionData {
        id: session
        modePath: root.stateDirectory + "/mode"
        wallpaperPath: root.stateDirectory + "/wallpaper"
        layoutPath: root.stateDirectory + "/layout"
    }

    Keyboard.KeyboardService {
        id: keyboard
        configPath: "/etc/desktop-session/layouts.json"
        remember: false
        onLayoutsChanged: {
            if (root.layoutRestored || layouts.length === 0)
                return;
            root.layoutRestored = true;
            select(session.shown.layoutIndex);
        }
    }

    Connections {
        target: Greetd
        function onStateChanged() {
            if (root.busy && root.pendingPassword !== "" && Greetd.state === GreetdState.Inactive)
                Greetd.createSession(session.profile.user);
        }
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                Greetd.respond(root.pendingPassword);
                root.pendingPassword = "";
            } else if (error) {
                root.error = message;
            }
        }
        function onAuthFailure(message) {
            root.reject("Wrong password");
        }
        function onReadyToLaunch() {
            root.leaving = true;
            launchDelay.start();
        }
        function onError(error) {
            Greetd.cancelSession();
            root.reject("Couldn’t sign in. Try again.");
        }
    }

    Process {
        id: power
    }

    Timer {
        id: launchDelay
        interval: 450
        onTriggered: Greetd.launch(["start-hyprland"], [], true)
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            readonly property bool focusedHere: modelData.name === root.focusedScreen
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "desktop-greeter"
            WlrLayershell.keyboardFocus: focusedHere ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "black"

            SessionSurface {
                id: greeterScreen
                anchors.fill: parent
                session: session
                focused: window.focusedHere
                showPower: true
                hint: root.busy ? "Signing in…" : "Type your password"
                error: root.error
                busy: root.busy
                rejections: root.rejections
                layoutLabel: keyboard.active?.label ?? ""
                onLayoutClicked: keyboard.next()
                onSubmitted: password => root.submit(password)
                onPowerRequested: action => {
                    power.command = ["systemctl", action];
                    power.running = true;
                }
                Connections {
                    target: root
                    function onLeavingChanged() {
                        if (root.leaving)
                            greeterScreen.leave();
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pam
import "keyboard" as Keyboard
import "session"
import "session/AuthModel.js" as Auth

ShellRoot {
    id: root
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""
    property var auth: Auth.initial(false)
    property string pendingPassword: ""
    property int rejections: 0

    function submitPassword(password) {
        if (passwordPam.active || auth.unlocked)
            return;
        auth = Auth.passwordSubmitted(auth);
        pendingPassword = password;
        passwordPam.start();
    }
    function settle() {
        if (auth.unlocked) {
            fingerprintPam.abort();
            passwordPam.abort();
            lock.locked = false;
            Qt.quit();
        } else if (auth.fingerprint === "listening" && !fingerprintPam.active) {
            fingerprintRestart.restart();
        }
    }

    SessionData {
        id: session
        modePath: root.stateHome + "/desktop-theme/mode"
        wallpaperPath: root.stateHome + "/desktop-theme/wallpaper"
    }

    Keyboard.KeyboardService {
        id: keyboard
        remember: false
    }

    PamContext {
        id: passwordPam
        config: "desktop-lock"
        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            respond(root.pendingPassword);
            root.pendingPassword = "";
        }
        onCompleted: result => {
            root.auth = Auth.passwordEnded(root.auth, result === PamResult.Success);
            if (!root.auth.unlocked)
                root.rejections++;
            root.settle();
        }
        onError: {
            root.auth = Auth.passwordEnded(root.auth, false);
            root.rejections++;
        }
    }

    PamContext {
        id: fingerprintPam
        config: "desktop-lock-fingerprint"
        onPamMessage: root.auth = Auth.fingerprintMessage(root.auth, message, messageIsError)
        onCompleted: result => {
            root.auth = Auth.fingerprintEnded(root.auth, result === PamResult.Success);
            root.settle();
        }
        onError: root.auth = Auth.fingerprintUnavailable(root.auth)
    }

    Timer {
        id: fingerprintRestart
        interval: 1200
        onTriggered: if (root.auth.fingerprint === "listening" && !fingerprintPam.active)
            fingerprintPam.start()
    }

    Process {
        command: ["desktop-fingerprint", "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                let status;
                try {
                    status = JSON.parse(text);
                } catch (_) {
                    return;
                }
                if (status.available && status.fingers.length > 0) {
                    root.auth = Auth.fingerprintFound(root.auth);
                    root.settle();
                }
            }
        }
    }

    WlSessionLock {
        id: lock
        locked: true

        WlSessionLockSurface {
            id: lockSurface
            color: "black"

            SessionSurface {
                anchors.fill: parent
                session: session
                focused: lockSurface.screen?.name === root.focusedScreen
                hint: Auth.hint(root.auth)
                error: root.auth.error
                busy: root.auth.checkingPassword
                fingerprintListening: root.auth.fingerprint === "listening"
                rejections: root.rejections
                layoutLabel: keyboard.active?.label ?? ""
                onLayoutClicked: keyboard.next()
                onSubmitted: password => root.submitPassword(password)
            }
        }
    }
}

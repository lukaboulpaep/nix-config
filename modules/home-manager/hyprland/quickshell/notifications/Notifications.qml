pragma ComponentBehavior: Bound
import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland

Scope {
    id: root
    required property var theme
    property bool historyOpened: false
    readonly property int defaultTimeout: 6000
    readonly property int agentTimeout: 12000
    readonly property var history: Array.from(server.trackedNotifications.values).reverse()
    readonly property var popups: history.filter(notification => popupIds.includes(notification.id)).slice(0, 5)
    property var popupIds: []
    property var unreadIds: []
    readonly property int unreadCount: history.filter(notification => unreadIds.includes(notification.id)).length
    property var arrivals: ({})
    property date now: new Date()

    function location(notification) {
        const session = notification.hints["x-tmux-session"];
        const window = notification.hints["x-tmux-window"];
        return session !== undefined && window !== undefined ? {
            session: String(session),
            window: String(window)
        } : null;
    }
    function header(notification) {
        const place = location(notification);
        const name = notification.appName || "Notification";
        return place ? name + " · " + place.session + " · tab " + place.window : name;
    }
    function age(notification) {
        const arrived = arrivals[notification.id];
        if (!arrived)
            return "";
        const minutes = Math.floor((now - arrived) / 60000);
        if (minutes < 1)
            return "now";
        if (minutes < 60)
            return minutes + " min";
        return Qt.formatTime(arrived, "HH:mm");
    }
    function hidePopup(notification) {
        popupIds = popupIds.filter(id => id !== notification.id);
    }
    function dismiss(notification) {
        hidePopup(notification);
        notification.dismiss();
    }
    function clear() {
        popupIds = [];
        for (const notification of history)
            notification.dismiss();
    }
    function activate(notification) {
        const place = location(notification);
        const action = notification.actions.find(entry => entry.identifier === "default");
        if (place) {
            focuser.command = ["sh", "-c", 'tmux switch-client -t "=$1:$2" && hyprctl dispatch \'hl.dsp.focus({ window = "class:com.mitchellh.ghostty" })\'', "agent-focus", place.session, place.window];
            focuser.running = true;
        }
        hidePopup(notification);
        if (action)
            action.invoke();
        else
            notification.dismiss();
    }

    onHistoryOpenedChanged: if (historyOpened) {
        popupIds = [];
        unreadIds = [];
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: notification => {
            notification.tracked = true;
            root.arrivals[notification.id] = new Date();
            root.now = new Date();
            if (!root.historyOpened) {
                root.popupIds = root.popupIds.concat([notification.id]);
                root.unreadIds = root.unreadIds.concat([notification.id]);
            }
            if (!notification.hints["suppress-sound"] && !chime.running)
                chime.running = true;
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.history.length > 0
        onTriggered: root.now = new Date()
    }

    Process {
        id: focuser
    }

    Process {
        id: chime
        command: ["pw-play", StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/desktop-notifications/message.oga"]
    }

    PanelWindow {
        id: popupWindow
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: root.popups.length > 0
        anchors {
            top: true
            right: true
        }
        margins {
            top: root.theme.barMargin + root.theme.barHeight + 8
            right: root.theme.barMargin
        }
        implicitWidth: 420 + 40
        implicitHeight: stack.implicitHeight + 32
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-notifications"
        color: "transparent"

        Column {
            id: stack
            x: 20
            y: 4
            width: 420
            spacing: 10

            Repeater {
                model: root.popups

                NotificationCard {
                    id: popup
                    required property var modelData
                    width: stack.width
                    height: implicitHeight
                    notification: modelData
                    service: root
                    fontFamily: root.theme.fontFamily
                    onClosed: root.hidePopup(modelData)
                    onRemoved: root.dismiss(modelData)

                    Timer {
                        running: !popup.critical && !popup.hovered
                        interval: popup.notification.expireTimeout > 0 ? popup.notification.expireTimeout : popup.agent ? root.agentTimeout : root.defaultTimeout
                        onTriggered: root.hidePopup(popup.notification)
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "notifications"
        function clear(): string {
            root.clear();
            return "Cleared";
        }
    }
}

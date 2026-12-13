pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Services.Polkit

Scope {
    id: prompt
    required property var theme
    readonly property var flow: agent.flow
    readonly property var profile: {
        try {
            return JSON.parse(profileFile.text());
        } catch (_) {
            return {};
        }
    }

    PolkitAgent {
        id: agent
    }

    FileView {
        id: profileFile
        path: "/etc/desktop-session/profile.json"
        blockLoading: true
        printErrors: false
    }

    PanelWindow {
        id: window
        visible: agent.isActive && prompt.flow !== null
        screen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-polkit"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: Qt.rgba(0.06, 0.06, 0.06, 0.55)

        onVisibleChanged: if (visible) {
            password.text = "";
            password.forceActiveFocus();
        }

        Connections {
            target: prompt.flow
            function onAuthenticationFailed() {
                password.text = "";
                shake.restart();
            }
            function onIsResponseRequiredChanged() {
                if (prompt.flow.isResponseRequired)
                    password.forceActiveFocus();
            }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 400
            height: column.implicitHeight + 56
            radius: 28
            color: "#1D1D1D"
            border {
                width: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }
            transform: Translate {
                id: offset
            }
            SequentialAnimation {
                id: shake
                NumberAnimation {
                    target: offset
                    property: "x"
                    to: -10
                    duration: 50
                }
                NumberAnimation {
                    target: offset
                    property: "x"
                    to: 8
                    duration: 70
                }
                NumberAnimation {
                    target: offset
                    property: "x"
                    to: 0
                    duration: 60
                }
            }

            Column {
                id: column
                anchors {
                    top: parent.top
                    topMargin: 28
                    horizontalCenter: parent.horizontalCenter
                }
                width: parent.width - 56
                spacing: 14

                ClippingRectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64
                    height: 64
                    radius: 32
                    color: "#2C2C2C"
                    Image {
                        anchors.fill: parent
                        source: prompt.profile.avatar ? "file://" + prompt.profile.avatar : ""
                        sourceSize: Qt.size(128, 128)
                        fillMode: Image.PreserveAspectCrop
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Authentication required"
                    color: "#F8F9F9"
                    font {
                        family: prompt.theme.fontFamily
                        pixelSize: 19
                        weight: Font.Medium
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: prompt.flow?.message ?? ""
                    color: "#B8B8B8"
                    font {
                        family: prompt.theme.fontFamily
                        pixelSize: 13
                    }
                }
                TextField {
                    id: password
                    width: parent.width
                    height: 46
                    visible: prompt.flow?.isResponseRequired ?? false
                    echoMode: prompt.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    placeholderText: (prompt.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    placeholderTextColor: "#8F8F8F"
                    color: "#F8F9F9"
                    leftPadding: 18
                    font {
                        family: prompt.theme.fontFamily
                        pixelSize: 15
                    }
                    background: Rectangle {
                        radius: 23
                        color: Qt.rgba(1, 1, 1, 0.08)
                        border {
                            width: 1
                            color: password.activeFocus ? prompt.theme.accent : Qt.rgba(1, 1, 1, 0.1)
                        }
                    }
                    onAccepted: prompt.flow.submit(text)
                    Keys.onEscapePressed: prompt.flow.cancelAuthenticationRequest()
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    visible: hintText.text !== ""
                    Image {
                        visible: /finger/i.test(hintText.text) && !(prompt.flow?.supplementaryIsError ?? false)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        source: "../settings/icons/fingerprints.svg"
                        sourceSize: Qt.size(32, 32)
                    }
                    Text {
                        id: hintText
                        text: prompt.flow?.supplementaryMessage ?? ""
                        color: prompt.flow?.supplementaryIsError ? "#FE6146" : "#B8B8B8"
                        font {
                            family: prompt.theme.fontFamily
                            pixelSize: 13
                        }
                    }
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    PromptButton {
                        text: "Cancel"
                        onClicked: prompt.flow.cancelAuthenticationRequest()
                    }
                    PromptButton {
                        text: "Authenticate"
                        primary: true
                        enabled: password.visible && password.text !== ""
                        onClicked: password.accepted()
                    }
                }
            }
        }
    }

    component PromptButton: Button {
        id: button
        property bool primary: false
        implicitHeight: 38
        leftPadding: 18
        rightPadding: 18
        opacity: enabled ? 1 : 0.45
        contentItem: Text {
            text: button.text
            color: button.primary ? "#1D1D1D" : "#F8F9F9"
            font {
                family: prompt.theme.fontFamily
                pixelSize: 13
                weight: Font.Medium
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 19
            color: button.primary ? prompt.theme.accent : button.hovered ? "#35312C" : "#2C2C2C"
        }
    }
}

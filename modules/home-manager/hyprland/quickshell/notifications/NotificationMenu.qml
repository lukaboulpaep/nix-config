pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

import ".." as BarComponents

PanelWindow {
    id: menu
    required property var theme
    required property var service
    property bool opened: false
    property int switchDirection: 0
    property alias switching: scene.switching
    property alias held: scene.held
    property var handoffFrom: null
    readonly property Item card: panel
    property real anchorCenter: width - theme.barMargin
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    mask: BarComponents.BarMenuMask {
        menuWindow: menu
        barBottom: menu.theme.barMargin + menu.theme.barHeight
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notification-history"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: opened || scene.visible
    function openOn(targetScreen) {
        screen = targetScreen;
        opened = true;
    }
    onOpenedChanged: if (opened) {
        scene.forceActiveFocus();
        scroll.contentItem.contentY = 0;
    }
    BarComponents.BarMenuScene {
        id: scene
        opened: menu.opened
        Keys.onEscapePressed: menu.opened = false
        MouseArea {
            anchors.fill: parent
            onClicked: menu.opened = false
        }
        RectangularShadow {
            anchors.fill: panel
            radius: panel.radius
            blur: 20
            offset.y: 4
            color: "#50000000"
        }
        BarComponents.BarMenuCard {
            id: panel
            menuWindow: menu
            objectName: "notificationPanel"
            anchors {
                top: parent.top
                topMargin: menu.theme.barMargin + menu.theme.barHeight + 8
            }
            x: Math.max(menu.theme.barMargin, Math.min(menu.anchorCenter - width / 2, (menu.screen?.width ?? menu.width) - width - menu.theme.barMargin))
            width: Math.min(460, (menu.screen?.width ?? menu.width) - 2 * menu.theme.barMargin)
            height: Math.min(body.implicitHeight + 86, menu.height - y - 16)
            color: "#1D1D1D"
            radius: 16
            border {
                width: 1
                color: "#383838"
            }
            MouseArea {
                anchors.fill: parent
            }
            Text {
                x: 22
                y: 18
                text: "Notifications"
                color: "#F8F9F9"
                font {
                    family: "serif"
                    pixelSize: 23
                }
            }
            Button {
                id: clearButton
                anchors {
                    right: parent.right
                    rightMargin: 22
                    top: parent.top
                    topMargin: 20
                }
                visible: menu.service.history.length > 0
                text: "Clear all"
                hoverEnabled: true
                leftPadding: 12
                rightPadding: 12
                topPadding: 6
                bottomPadding: 6
                onClicked: menu.service.clear()
                contentItem: Text {
                    text: clearButton.text
                    color: "#F8F9F9"
                    font {
                        family: menu.theme.fontFamily
                        pixelSize: 12
                        weight: Font.Medium
                    }
                }
                background: Rectangle {
                    radius: 8
                    color: clearButton.down ? "#37312A" : clearButton.hovered ? "#2D2D2D" : "#242424"
                    border {
                        width: 1
                        color: clearButton.visualFocus ? "#F8F9F9" : "#343434"
                    }
                }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }
            ScrollView {
                id: scroll
                anchors {
                    fill: parent
                    leftMargin: 22
                    rightMargin: 22
                    topMargin: 64
                    bottomMargin: 22
                }
                contentWidth: availableWidth
                contentHeight: body.implicitHeight
                clip: true
                Component.onCompleted: contentItem.boundsBehavior = Flickable.StopAtBounds
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded
                Column {
                    id: body
                    width: scroll.availableWidth
                    spacing: 8
                    Text {
                        width: parent.width
                        visible: menu.service.history.length === 0
                        topPadding: 8
                        bottomPadding: 12
                        text: "No notifications"
                        horizontalAlignment: Text.AlignHCenter
                        color: "#777777"
                        font {
                            family: menu.theme.fontFamily
                            pixelSize: 13
                        }
                    }
                    Repeater {
                        model: menu.service.history
                        NotificationCard {
                            required property var modelData
                            width: body.width
                            height: implicitHeight
                            shadow: false
                            notification: modelData
                            service: menu.service
                            fontFamily: menu.theme.fontFamily
                            onClosed: menu.service.dismiss(modelData)
                            onRemoved: menu.service.dismiss(modelData)
                            onActivated: menu.opened = false
                        }
                    }
                }
            }
        }
    }
}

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
    readonly property string defaultName: service.layouts.find(entry => entry.key === service.defaultKey)?.name ?? "the default layout"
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
    WlrLayershell.namespace: "quickshell-keyboard"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: opened || scene.visible
    function openOn(targetScreen) {
        screen = targetScreen;
        opened = true;
    }
    onOpenedChanged: if (opened) {
        scene.forceActiveFocus();
        service.refresh();
    }
    component Label: Text {
        textFormat: Text.PlainText
        color: "#B8B8B8"
        font {
            family: menu.theme.fontFamily
            pixelSize: 12
        }
        wrapMode: Text.WordWrap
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
            objectName: "keyboardPanel"
            anchors {
                top: parent.top
                topMargin: menu.theme.barMargin + menu.theme.barHeight + 8
            }
            x: Math.max(menu.theme.barMargin, Math.min(menu.anchorCenter - width / 2, (menu.screen?.width ?? menu.width) - width - menu.theme.barMargin))
            width: Math.min(360, (menu.screen?.width ?? menu.width) - 2 * menu.theme.barMargin)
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
                text: "Keyboard"
                color: "#F8F9F9"
                font {
                    family: "serif"
                    pixelSize: 23
                }
            }
            Column {
                id: body
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 22
                    rightMargin: 22
                    topMargin: 64
                }
                spacing: 9
                Label {
                    text: "Layout"
                    color: "#F8F9F9"
                    font {
                        pixelSize: 13
                        weight: Font.Medium
                    }
                }
                Repeater {
                    model: menu.service.layouts
                    Button {
                        id: choice
                        required property var modelData
                        required property int index
                        readonly property bool selected: menu.service.activeIndex === index
                        readonly property bool builtIn: modelData.key === menu.service.defaultKey
                        width: body.width
                        height: 57
                        leftPadding: 13
                        rightPadding: 14
                        hoverEnabled: true
                        Accessible.name: modelData.name
                        Accessible.description: selected ? "Selected keyboard layout" : "Switch keyboard layout"
                        onClicked: menu.service.select(index)
                        background: Rectangle {
                            radius: 10
                            color: choice.down ? "#37312A" : choice.selected ? "#302B25" : choice.hovered ? "#2D2D2D" : "#242424"
                            border {
                                width: 1
                                color: choice.visualFocus ? "#F8F9F9" : choice.selected ? "#76654F" : "#343434"
                            }
                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }
                        }
                        contentItem: Item {
                            Rectangle {
                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                }
                                width: 30
                                height: 22
                                radius: 6
                                color: "transparent"
                                border {
                                    width: 1
                                    color: choice.selected ? "#D6B48C" : "#777777"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: choice.modelData.label
                                    color: choice.selected ? "#D6B48C" : "#B8B8B8"
                                    font {
                                        family: menu.theme.fontFamily
                                        pixelSize: 10
                                        weight: Font.DemiBold
                                    }
                                }
                            }
                            Column {
                                x: 42
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 70
                                spacing: 3
                                Label {
                                    width: parent.width
                                    text: choice.modelData.name
                                    elide: Text.ElideRight
                                    wrapMode: Text.NoWrap
                                    color: choice.selected ? "#D6B48C" : "#F8F9F9"
                                    font {
                                        pixelSize: 13
                                        weight: Font.Medium
                                    }
                                }
                                Label {
                                    width: parent.width
                                    text: choice.builtIn ? "Built-in keyboard" : choice.modelData.variant ? choice.modelData.layout + " · " + choice.modelData.variant : choice.modelData.layout
                                    elide: Text.ElideRight
                                    wrapMode: Text.NoWrap
                                }
                            }
                            Rectangle {
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                }
                                width: 16
                                height: 16
                                radius: 8
                                color: "transparent"
                                border {
                                    width: 1
                                    color: choice.selected ? "#D6B48C" : "#777777"
                                }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: "#D6B48C"
                                    visible: choice.selected
                                }
                            }
                        }
                        HoverHandler {
                            cursorShape: Qt.PointingHandCursor
                        }
                    }
                }
                Label {
                    width: parent.width
                    topPadding: 4
                    text: "Your choice is kept across rebuilds and restarts. Unplugging an external display switches back to " + menu.defaultName + ". Super + Space cycles layouts."
                }
            }
        }
    }
}

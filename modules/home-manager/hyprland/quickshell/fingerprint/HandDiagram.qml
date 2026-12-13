pragma ComponentBehavior: Bound
import QtQuick

Row {
    id: diagram
    property var enrolled: []
    property string selected: ""
    property string active: ""
    property color accent: "#D6B48C"
    signal fingerClicked(string finger)
    spacing: 36

    readonly property var shape: [
        {
            finger: "thumb",
            x: 12,
            y: 108,
            height: 74,
            rotation: -38
        },
        {
            finger: "index-finger",
            x: 46,
            y: 30,
            height: 96,
            rotation: -4
        },
        {
            finger: "middle-finger",
            x: 77,
            y: 14,
            height: 110,
            rotation: 0
        },
        {
            finger: "ring-finger",
            x: 108,
            y: 26,
            height: 98,
            rotation: 4
        },
        {
            finger: "little-finger",
            x: 139,
            y: 52,
            height: 76,
            rotation: 9
        }
    ]

    Repeater {
        model: ["left", "right"]

        Item {
            id: hand
            required property string modelData
            width: 192
            height: 220
            transform: Scale {
                origin.x: hand.width / 2
                xScale: hand.modelData === "left" ? -1 : 1
            }

            Repeater {
                model: diagram.shape

                Rectangle {
                    id: finger
                    required property var modelData
                    readonly property string name: hand.modelData + "-" + modelData.finger
                    readonly property bool isEnrolled: diagram.enrolled.includes(name)
                    readonly property bool isActive: diagram.active === name
                    x: modelData.x
                    y: modelData.y
                    width: 27
                    height: modelData.height
                    radius: 13.5
                    rotation: modelData.rotation
                    transformOrigin: Item.Bottom
                    color: isEnrolled ? diagram.accent : fingerMouse.containsMouse ? "#3A3A3A" : "#2C2C2C"
                    border {
                        width: diagram.selected === name || isActive ? 2 : 0
                        color: "#F8F9F9"
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: name.replace(/-/g, " ")
                    Behavior on color {
                        ColorAnimation {
                            duration: 160
                        }
                    }
                    SequentialAnimation on opacity {
                        running: finger.isActive
                        loops: Animation.Infinite
                        onRunningChanged: if (!running)
                            finger.opacity = 1
                        NumberAnimation {
                            to: 0.45
                            duration: 700
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 1
                            duration: 700
                            easing.type: Easing.InOutSine
                        }
                    }
                    MouseArea {
                        id: fingerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: diagram.enabled
                        cursorShape: Qt.PointingHandCursor
                        onClicked: diagram.fingerClicked(finger.name)
                    }
                }
            }

            Rectangle {
                x: 38
                y: 112
                width: 132
                height: 104
                radius: 42
                color: "#262626"
            }
        }
    }
}

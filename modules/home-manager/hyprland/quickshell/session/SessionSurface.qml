pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.UPower

Item {
    id: surface
    required property var session
    property bool focused: true
    property bool showPower: false
    property string hint: ""
    property string error: ""
    property bool busy: false
    property bool fingerprintListening: false
    property string layoutLabel: ""
    property int rejections: 0
    property real presence: 0
    signal submitted(string password)
    signal departed
    signal layoutClicked
    signal powerRequested(string action)

    readonly property color glass: "#1D1D1D"
    readonly property color text: "#F8F9F9"
    readonly property color mutedText: "#B8B8B8"
    readonly property color accent: session.palette.accent ?? "#D6B48C"
    readonly property color danger: "#FE6146"
    readonly property string fontFamily: session.fontFamily

    function clearPassword() {
        password.text = "";
    }
    function shake() {
        shakeAnimation.restart();
    }
    function leave() {
        arrive.stop();
        departure.start();
    }

    opacity: presence
    Component.onCompleted: arrive.start()

    NumberAnimation {
        id: arrive
        target: surface
        property: "presence"
        to: 1
        duration: 520
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: departure
        target: surface
        property: "presence"
        to: 0
        duration: 420
        easing.type: Easing.InOutCubic
        onFinished: surface.departed()
    }

    onErrorChanged: if (error)
        shake()
    onRejectionsChanged: clearPassword()
    onFocusedChanged: if (focused)
        password.forceActiveFocus()

    Image {
        id: wallpaper
        anchors.fill: parent
        source: surface.session.shown.wallpaper
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(surface.width, surface.height)
        asynchronous: true
        visible: false
    }
    Rectangle {
        anchors.fill: parent
        color: surface.session.palette.background ?? "#1D1B19"
    }
    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        blurEnabled: true
        blur: surface.presence
        blurMax: 64
        saturation: 0.1
        autoPaddingEnabled: false
        opacity: wallpaper.status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 400
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(0, 0, 0, 0.28)
            }
            GradientStop {
                position: 0.55
                color: Qt.rgba(0, 0, 0, 0.12)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(0, 0, 0, 0.36)
            }
        }
    }

    Item {
        id: content
        anchors.fill: parent

        Column {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.14 - (1 - surface.presence) * 28)
            spacing: 2
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#000000"
                shadowOpacity: 0.35
                shadowBlur: 0.8
            }
            property date now: new Date()
            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: clock.now = new Date()
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.now, "HH:mm")
                color: surface.text
                font {
                    family: surface.fontFamily
                    pixelSize: 112
                    weight: Font.Light
                    letterSpacing: -4
                    features: {
                        "tnum": 1
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.now, "dddd d MMMM")
                color: surface.text
                opacity: 0.85
                font {
                    family: surface.fontFamily
                    pixelSize: 20
                }
            }
        }

        Rectangle {
            id: card
            visible: surface.focused
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.5)
            width: 360
            height: cardColumn.implicitHeight + 56
            radius: 28
            color: Qt.rgba(0.11, 0.11, 0.11, 0.62)
            border {
                width: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }
            scale: 0.94 + 0.06 * surface.presence
            transform: Translate {
                id: shakeOffset
                y: (1 - surface.presence) * 36
            }
            SequentialAnimation {
                id: shakeAnimation
                NumberAnimation {
                    target: shakeOffset
                    property: "x"
                    to: -10
                    duration: 50
                }
                NumberAnimation {
                    target: shakeOffset
                    property: "x"
                    to: 8
                    duration: 70
                }
                NumberAnimation {
                    target: shakeOffset
                    property: "x"
                    to: -4
                    duration: 60
                }
                NumberAnimation {
                    target: shakeOffset
                    property: "x"
                    to: 0
                    duration: 60
                }
            }

            Column {
                id: cardColumn
                anchors {
                    top: parent.top
                    topMargin: 28
                    horizontalCenter: parent.horizontalCenter
                }
                width: parent.width - 56
                spacing: 14

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 104
                    height: 104
                    radius: 52
                    color: "transparent"
                    border {
                        width: 2
                        color: surface.accent
                    }
                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: 94
                        height: 94
                        radius: 47
                        color: "#2C2C2C"
                        Image {
                            anchors.fill: parent
                            source: surface.session.profile.avatar ? "file://" + surface.session.profile.avatar : ""
                            sourceSize: Qt.size(188, 188)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: surface.session.profile.name ?? ""
                    color: surface.text
                    font {
                        family: surface.fontFamily
                        pixelSize: 21
                        weight: Font.Medium
                    }
                }

                Item {
                    width: parent.width
                    height: 6
                }

                TextField {
                    id: password
                    width: parent.width
                    height: 48
                    focus: surface.focused
                    enabled: !surface.busy
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    placeholderText: "Password"
                    placeholderTextColor: surface.mutedText
                    color: surface.text
                    selectionColor: surface.accent
                    leftPadding: 18
                    rightPadding: 56
                    verticalAlignment: TextInput.AlignVCenter
                    font {
                        family: surface.fontFamily
                        pixelSize: 15
                        letterSpacing: echoMode === TextInput.Password && text ? 2 : 0
                    }
                    background: Rectangle {
                        radius: 24
                        color: Qt.rgba(1, 1, 1, password.activeFocus ? 0.12 : 0.08)
                        border {
                            width: 1
                            color: surface.error ? surface.danger : password.activeFocus ? surface.accent : Qt.rgba(1, 1, 1, 0.1)
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }
                    onAccepted: if (text)
                        surface.submitted(text)
                    Keys.onEscapePressed: text = ""
                    Component.onCompleted: if (surface.focused)
                        forceActiveFocus()

                    Rectangle {
                        anchors {
                            right: parent.right
                            rightMargin: 6
                            verticalCenter: parent.verticalCenter
                        }
                        width: 36
                        height: 36
                        radius: 18
                        color: surface.accent
                        opacity: password.text || surface.busy ? 1 : 0.35
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: surface.busy ? "…" : "→"
                            color: "#1D1D1D"
                            font {
                                family: surface.fontFamily
                                pixelSize: 18
                                weight: Font.DemiBold
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: password.accepted()
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Image {
                        id: fingerprintIcon
                        visible: surface.fingerprintListening && !surface.error
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        source: "../settings/icons/fingerprints.svg"
                        sourceSize: Qt.size(32, 32)
                        SequentialAnimation on opacity {
                            running: fingerprintIcon.visible
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: 1
                                to: 0.35
                                duration: 1100
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                from: 0.35
                                to: 1
                                duration: 1100
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                    Text {
                        text: surface.error || surface.hint
                        color: surface.error ? surface.danger : surface.mutedText
                        font {
                            family: surface.fontFamily
                            pixelSize: 13
                        }
                    }
                }
            }
        }

        Row {
            visible: surface.showPower
            anchors {
                left: parent.left
                bottom: parent.bottom
                margins: 28
            }
            spacing: 12
            Repeater {
                model: [
                    {
                        action: "reboot",
                        icon: "restart",
                        label: "Restart"
                    },
                    {
                        action: "poweroff",
                        icon: "power",
                        label: "Power off"
                    }
                ]
                PowerButton {}
            }
        }

        Row {
            anchors {
                right: parent.right
                bottom: parent.bottom
                margins: 28
            }
            spacing: 10
            Pill {
                visible: surface.layoutLabel !== ""
                label: surface.layoutLabel
                clickable: true
                onClicked: surface.layoutClicked()
            }
            Pill {
                visible: UPower.displayDevice.ready && UPower.displayDevice.isLaptopBattery
                label: Math.round(UPower.displayDevice.percentage * 100) + "%" + (UPower.onBattery ? "" : " · Charging")
            }
        }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool clickable: false
        signal clicked
        implicitWidth: pillText.implicitWidth + 28
        implicitHeight: 34
        radius: 17
        color: Qt.rgba(0.11, 0.11, 0.11, pillMouse.containsMouse ? 0.75 : 0.55)
        Text {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            color: surface.text
            font {
                family: surface.fontFamily
                pixelSize: 13
                weight: Font.Medium
            }
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            enabled: pill.clickable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component PowerButton: Rectangle {
        id: button
        required property var modelData
        property bool armed: false
        implicitWidth: armed ? confirmText.implicitWidth + 64 : 44
        implicitHeight: 44
        radius: 22
        color: armed ? surface.danger : Qt.rgba(0.11, 0.11, 0.11, buttonMouse.containsMouse ? 0.75 : 0.55)
        Accessible.name: modelData.label
        Behavior on implicitWidth {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Image {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            source: "../settings/icons/" + button.modelData.icon + ".svg"
            sourceSize: Qt.size(40, 40)
        }
        Text {
            id: confirmText
            visible: button.armed
            x: 42
            anchors.verticalCenter: parent.verticalCenter
            text: button.modelData.label + "?"
            color: "#1D1D1D"
            font {
                family: surface.fontFamily
                pixelSize: 13
                weight: Font.DemiBold
            }
        }
        Timer {
            id: disarm
            interval: 3000
            onTriggered: button.armed = false
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (button.armed)
                    surface.powerRequested(button.modelData.action);
                button.armed = !button.armed;
                disarm.restart();
            }
        }
    }
}

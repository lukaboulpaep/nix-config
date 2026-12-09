import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: entry
    required property var notification
    required property var service
    required property string fontFamily
    property bool shadow: true
    property bool hovered: hover.hovered
    readonly property bool agent: service.location(notification) !== null
    readonly property bool critical: notification.urgency === 2
    signal closed
    signal activated
    signal removed
    property bool removing: false

    implicitHeight: card.implicitHeight
    clip: false

    function swipeAway(direction, remove = false) {
        removing = remove;
        release.to = direction * (width + 40);
        release.start();
    }

    RectangularShadow {
        visible: entry.shadow
        anchors.fill: card
        radius: card.radius
        blur: 20
        offset.y: 4
        color: "#50000000"
        opacity: card.opacity
    }

    Rectangle {
        id: card
        width: entry.width
        height: entry.height
        implicitHeight: Math.max(content.implicitHeight, badge.height) + 36
        opacity: 1 - Math.min(0.8, Math.abs(x) / width)
        radius: 16
        color: entry.shadow ? "#1D1D1D" : hover.hovered ? "#2D2D2D" : "#242424"
        border.width: 1
        border.color: entry.critical ? "#D6B48C" : entry.shadow ? "#383838" : "#343434"
        antialiasing: true

        Behavior on x {
            enabled: !drag.active && !release.running
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        NumberAnimation {
            id: release
            target: card
            property: "x"
            duration: 160
            easing.type: Easing.InCubic
            onFinished: entry.removing ? entry.removed() : entry.closed()
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        DragHandler {
            id: drag
            target: card
            yAxis.enabled: false
            onActiveChanged: if (!active) {
                if (Math.abs(card.x) > card.width * 0.3)
                    entry.swipeAway(card.x > 0 ? 1 : -1);
                else
                    card.x = 0;
            }
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onTapped: (point, button) => {
                if (button === Qt.RightButton) {
                    entry.swipeAway(1);
                    return;
                }
                entry.service.activate(entry.notification);
                entry.activated();
            }
        }

        Rectangle {
            id: badge
            x: 18
            y: 18
            width: 40
            height: 40
            radius: 10
            color: entry.agent ? "#302B25" : "#2A2A2A"
            border.width: 1
            border.color: entry.agent ? "#76654F" : "#343434"

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: 24
                height: 24
                visible: !entry.agent && status === Image.Ready
                source: entry.agent ? "" : entry.notification.image || (entry.notification.appIcon ? Quickshell.iconPath(entry.notification.appIcon, true) : "")
                sourceSize: Qt.size(48, 48)
                fillMode: Image.PreserveAspectFit
            }
            Text {
                anchors.centerIn: parent
                visible: !appIcon.visible
                text: entry.agent ? "✻" : "󰂚"
                color: entry.agent ? "#D6B48C" : "#B8B8B8"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 20
            }
        }

        Column {
            id: content
            anchors {
                left: badge.right
                right: parent.right
                top: parent.top
                leftMargin: 14
                rightMargin: 40
                topMargin: 18
            }
            spacing: 4

            Row {
                width: parent.width
                spacing: 6
                Text {
                    width: Math.min(implicitWidth, parent.width - age.implicitWidth - 6)
                    text: entry.service.header(entry.notification)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: entry.agent ? "#D6B48C" : "#B8B8B8"
                    font.family: entry.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                Text {
                    id: age
                    text: entry.service.age(entry.notification)
                    textFormat: Text.PlainText
                    color: "#777777"
                    font.family: entry.fontFamily
                    font.pixelSize: 12
                }
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: entry.notification.summary
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                color: "#F8F9F9"
                font.family: entry.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: entry.notification.body
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 5
                elide: Text.ElideRight
                color: "#B8B8B8"
                font.family: entry.fontFamily
                font.pixelSize: 13
            }
        }

        Rectangle {
            id: closeButton
            anchors {
                top: parent.top
                right: parent.right
                margins: 12
            }
            width: 22
            height: 22
            radius: 11
            visible: hover.hovered
            color: closeArea.containsMouse ? "#3A3A3A" : "#2A2A2A"
            border.width: 1
            border.color: "#383838"
            Accessible.role: Accessible.Button
            Accessible.name: "Close notification"
            Repeater {
                model: [45, -45]
                Rectangle {
                    required property int modelData
                    anchors.centerIn: parent
                    width: 10
                    height: 1.5
                    radius: 0.75
                    rotation: modelData
                    color: "#F8F9F9"
                    antialiasing: true
                }
            }
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: entry.swipeAway(1, true)
            }
        }
    }
}

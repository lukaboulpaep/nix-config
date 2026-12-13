import QtQuick

Canvas {
    id: ring
    property real value: 0
    property color color: "#D6B48C"
    property color track: "#2C2C2C"
    property real lineWidth: 6
    implicitWidth: 72
    implicitHeight: 72
    onValueChanged: requestPaint()
    onColorChanged: requestPaint()
    Behavior on value {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutCubic
        }
    }
    onPaint: {
        const context = getContext("2d");
        const radius = Math.min(width, height) / 2 - lineWidth;
        context.reset();
        context.lineWidth = lineWidth;
        context.lineCap = "round";
        context.strokeStyle = track;
        context.beginPath();
        context.arc(width / 2, height / 2, radius, 0, 2 * Math.PI);
        context.stroke();
        if (value <= 0)
            return;
        context.strokeStyle = color;
        context.beginPath();
        context.arc(width / 2, height / 2, radius, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(1, value));
        context.stroke();
    }
}

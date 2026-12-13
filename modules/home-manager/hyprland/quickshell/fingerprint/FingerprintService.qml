import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: service
    property bool available: false
    property var fingers: []
    property int stages: 0
    property string operation: ""
    property string finger: ""
    property int stage: 0
    property string message: ""
    property var result: null
    property string enrollAfterDelete: ""
    readonly property bool busy: helper.running

    function refresh() {
        run("", ["status"]);
    }
    function enroll(name) {
        run("enroll", ["enroll", name], name);
    }
    function verify() {
        run("verify", ["verify"]);
    }
    function remove(name) {
        run("delete", ["delete", name], name);
    }
    function reenroll(name) {
        if (helper.running)
            return;
        enrollAfterDelete = name;
        remove(name);
    }
    function cancel() {
        if (helper.running && operation !== "")
            helper.signal(15);
    }
    function clearResult() {
        result = null;
    }
    function run(kind, args, name) {
        if (helper.running)
            return;
        operation = kind;
        finger = name ?? "";
        stage = 0;
        result = null;
        message = kind === "enroll" ? "Touch the sensor" : kind === "verify" ? "Touch the sensor with an enrolled finger" : "";
        helper.command = ["desktop-fingerprint"].concat(args);
        helper.running = true;
    }
    function handle(event) {
        if (event.event === "status") {
            available = event.available;
            fingers = event.fingers;
            stages = event.stages;
        } else if (event.event === "progress") {
            stage = event.stage;
            message = event.message;
        } else if (event.event === "done") {
            if (event.ok && operation === "enroll")
                stage = stages;
            message = "";
            result = {
                kind: operation,
                ok: event.ok,
                finger: event.finger,
                error: event.error
            };
        }
    }

    Process {
        id: helper
        stdout: SplitParser {
            onRead: line => {
                try {
                    service.handle(JSON.parse(line));
                } catch (_) {}
            }
        }
        onExited: {
            const finished = service.operation;
            const next = service.enrollAfterDelete;
            service.operation = "";
            service.enrollAfterDelete = "";
            if (finished === "enroll")
                Qt.callLater(service.refresh);
            else if (finished === "delete" && next && service.result?.ok)
                Qt.callLater(service.enroll, next);
        }
    }
}

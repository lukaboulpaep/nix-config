"""Fingerprint enrollment over fprintd, reported as JSON lines on stdout."""
import json
import signal
import sys

from gi.repository import Gio, GLib

FINGERS = [
    f"{hand}-{finger}"
    for hand in ("left", "right")
    for finger in ("thumb", "index-finger", "middle-finger", "ring-finger", "little-finger")
]

GUIDANCE = {
    "enroll-retry-scan": "Try that again",
    "enroll-swipe-too-short": "Try that again",
    "enroll-finger-not-centered": "Centre your finger on the sensor",
    "enroll-remove-and-retry": "Lift your finger and try again",
    "verify-retry-scan": "Try that again",
    "verify-swipe-too-short": "Try that again",
    "verify-finger-not-centered": "Centre your finger on the sensor",
    "verify-remove-and-retry": "Lift your finger and try again",
}

FAILURES = {
    "enroll-duplicate": "This finger is already enrolled.",
    "enroll-data-full": "The sensor is full. Delete a finger first.",
    "enroll-disconnected": "The sensor was disconnected.",
    "verify-disconnected": "The sensor was disconnected.",
    "verify-no-match": "Not recognised. Try another finger.",
}

ERRORS = {
    "PermissionDenied": "Authentication was cancelled.",
    "AlreadyInUse": "The sensor is busy. Try again in a moment.",
    "NoSuchDevice": "No fingerprint reader was found.",
    "PrintsNotDeleted": "Couldn’t delete that finger. Try again.",
}

GENERIC_ERROR = "Something went wrong. Try again."


class DeviceError(Exception):
    def __init__(self, name):
        super().__init__(name)
        self.name = name


class Session:
    def __init__(self, device, emit, on_finished=lambda: None):
        self.device = device
        self.emit = emit
        self.on_finished = on_finished
        self.action = None
        self.finger = ""
        self.stage = 0
        self.claimed = False
        self.started = False
        self.finished = False

    def status(self):
        try:
            fingers = self.device.list_enrolled()
        except DeviceError as error:
            if error.name != "NoEnrolledPrints":
                self.emit(event="status", available=False, fingers=[], stages=0)
                return
            fingers = []
        self.emit(event="status", available=True, fingers=fingers, stages=self.device.stages)

    def enroll(self, finger):
        self.action, self.finger = "enroll", finger
        if finger not in FINGERS:
            self.finish(False, "Unknown finger.")
            return
        self.start(lambda: self.device.enroll_start(finger))

    def verify(self):
        self.action = "verify"
        self.start(self.device.verify_start)

    def delete(self, finger):
        self.action, self.finger = "delete", finger
        if finger not in FINGERS:
            self.finish(False, "Unknown finger.")
            return
        try:
            self.claim()
            self.device.delete(finger)
        except DeviceError as error:
            self.finish(False, ERRORS.get(error.name, GENERIC_ERROR))
            return
        self.release()
        self.status()
        self.finish(True)

    def cancel(self):
        if self.action in ("enroll", "verify"):
            self.finish(False, "Cancelled.")

    def enroll_status(self, result, done):
        if result == "enroll-stage-passed":
            self.stage += 1
            early = self.stage < self.device.stages / 2
            message = "Lift and touch again" if early else "Move your finger slightly and touch again"
            self.progress(message, retry=False)
        elif result in GUIDANCE:
            self.progress(GUIDANCE[result], retry=True)
        elif result == "enroll-completed":
            self.finish(True)
        else:
            self.finish(False, FAILURES.get(result, GENERIC_ERROR))

    def verify_finger_selected(self, finger):
        self.finger = "" if finger == "any" else finger

    def verify_status(self, result, done):
        if result == "verify-match":
            self.finish(True)
        elif result in GUIDANCE and not done:
            self.progress(GUIDANCE[result], retry=True)
        else:
            self.finish(False, FAILURES.get(result, GENERIC_ERROR))

    def progress(self, message, retry):
        self.emit(event="progress", stage=self.stage, stages=self.device.stages, message=message, retry=retry)

    def start(self, begin):
        try:
            self.claim()
            begin()
        except DeviceError as error:
            self.finish(False, ERRORS.get(error.name, GENERIC_ERROR))
            return
        self.started = True

    def claim(self):
        self.device.claim()
        self.claimed = True

    def release(self):
        if self.claimed:
            self.claimed = False
            try:
                self.device.release()
            except DeviceError:
                pass

    def finish(self, ok, error=""):
        if self.finished:
            return
        self.finished = True
        if self.started:
            stop = self.device.enroll_stop if self.action == "enroll" else self.device.verify_stop
            try:
                stop()
            except DeviceError:
                pass
        self.release()
        self.emit(event="done", ok=ok, error=error, finger=self.finger)
        self.on_finished()


class FprintdDevice:
    service = "net.reactivated.Fprint"
    interface = "net.reactivated.Fprint.Device"
    interactive_timeout = 600000

    def __init__(self):
        self.bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        self.missing = None
        self.proxy = None
        self.stages = 0
        try:
            manager = Gio.DBusProxy.new_sync(self.bus, Gio.DBusProxyFlags.NONE, None, self.service,
                                             "/net/reactivated/Fprint/Manager", "net.reactivated.Fprint.Manager", None)
            path = self.call(manager, "GetDefaultDevice", None).unpack()[0]
        except DeviceError as error:
            self.missing = error.name
            return
        self.proxy = Gio.DBusProxy.new_sync(self.bus, Gio.DBusProxyFlags.NONE, None, self.service, path, self.interface, None)
        stages = self.proxy.get_cached_property("num-enroll-stages")
        self.stages = stages.unpack() if stages else 0

    def call(self, proxy, method, parameters, timeout=-1):
        try:
            return proxy.call_sync(method, parameters, Gio.DBusCallFlags.NONE, timeout, None)
        except GLib.Error as error:
            remote = Gio.DBusError.get_remote_error(error) or ""
            raise DeviceError(remote.rsplit(".", 1)[-1] or "Unknown") from error

    def device_call(self, method, parameters=None, timeout=-1):
        if self.missing:
            raise DeviceError(self.missing)
        return self.call(self.proxy, method, parameters, timeout)

    def list_enrolled(self):
        return list(self.device_call("ListEnrolledFingers", GLib.Variant("(s)", ("",))).unpack()[0])

    def claim(self):
        self.device_call("Claim", GLib.Variant("(s)", ("",)), self.interactive_timeout)

    def release(self):
        self.device_call("Release")

    def enroll_start(self, finger):
        self.device_call("EnrollStart", GLib.Variant("(s)", (finger,)), self.interactive_timeout)

    def enroll_stop(self):
        self.device_call("EnrollStop")

    def verify_start(self):
        self.device_call("VerifyStart", GLib.Variant("(s)", ("any",)), self.interactive_timeout)

    def verify_stop(self):
        self.device_call("VerifyStop")

    def delete(self, finger):
        self.device_call("DeleteEnrolledFinger", GLib.Variant("(s)", (finger,)), self.interactive_timeout)

    def subscribe(self, session):
        handlers = {
            "EnrollStatus": session.enroll_status,
            "VerifyStatus": session.verify_status,
            "VerifyFingerSelected": session.verify_finger_selected,
        }

        def received(proxy, sender, name, parameters):
            if name in handlers:
                handlers[name](*parameters.unpack())
        if self.proxy:
            self.proxy.connect("g-signal", received)


def main():
    def emit(**event):
        print(json.dumps(event), flush=True)

    command = sys.argv[1:2] or ["status"]
    argument = sys.argv[2] if len(sys.argv) > 2 else ""
    loop = GLib.MainLoop()
    device = FprintdDevice()
    session = Session(device, emit, loop.quit)
    device.subscribe(session)
    for number in (signal.SIGINT, signal.SIGTERM):
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, number, lambda: session.cancel() or False)

    if command[0] == "status":
        session.status()
    elif command[0] == "delete":
        session.delete(argument)
    elif command[0] in ("enroll", "verify"):
        session.enroll(argument) if command[0] == "enroll" else session.verify()
        if not session.finished:
            loop.run()
    else:
        print("Usage: desktop-fingerprint [status|enroll FINGER|verify|delete FINGER]", file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    main()

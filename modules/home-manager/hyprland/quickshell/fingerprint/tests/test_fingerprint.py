import importlib.util
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("fingerprint", pathlib.Path(__file__).parents[1] / "fingerprint.py")
fingerprint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fingerprint)


class FakeDevice:
    stages = 4

    def __init__(self, enrolled=(), missing=False):
        self.enrolled = list(enrolled)
        self.missing = missing
        self.calls = []
        self.claimed = False

    def list_enrolled(self):
        if self.missing:
            raise fingerprint.DeviceError("NoSuchDevice")
        if not self.enrolled:
            raise fingerprint.DeviceError("NoEnrolledPrints")
        return list(self.enrolled)

    def claim(self):
        self.claimed = True
        self.calls.append("claim")

    def release(self):
        self.claimed = False
        self.calls.append("release")

    def enroll_start(self, finger):
        self.calls.append(("enroll", finger))

    def enroll_stop(self):
        self.calls.append("enroll_stop")

    def verify_start(self):
        self.calls.append("verify")

    def verify_stop(self):
        self.calls.append("verify_stop")

    def delete(self, finger):
        self.enrolled.remove(finger)
        self.calls.append(("delete", finger))


class FingerprintTests(unittest.TestCase):
    def session(self, device):
        self.events = []
        return fingerprint.Session(device, lambda **event: self.events.append(event))

    def test_status_lists_enrolled_fingers(self):
        self.session(FakeDevice(["right-index-finger"])).status()
        self.assertEqual(self.events, [{"event": "status", "available": True, "fingers": ["right-index-finger"], "stages": 4}])

    def test_status_without_prints_is_empty(self):
        self.session(FakeDevice()).status()
        self.assertEqual(self.events[-1]["fingers"], [])
        self.assertTrue(self.events[-1]["available"])

    def test_status_without_reader_is_unavailable(self):
        self.session(FakeDevice(missing=True)).status()
        self.assertEqual(self.events, [{"event": "status", "available": False, "fingers": [], "stages": 0}])

    def test_enrollment_reports_each_stage_until_done(self):
        device = FakeDevice()
        session = self.session(device)
        session.enroll("left-thumb")
        for _ in range(3):
            session.enroll_status("enroll-stage-passed", False)
        session.enroll_status("enroll-completed", True)
        progress = [event for event in self.events if event["event"] == "progress"]
        self.assertEqual([event["stage"] for event in progress], [1, 2, 3])
        self.assertEqual(progress[0]["message"], "Lift and touch again")
        self.assertEqual(progress[-1]["message"], "Move your finger slightly and touch again")
        self.assertEqual(self.events[-1], {"event": "done", "ok": True, "error": "", "finger": "left-thumb"})
        self.assertEqual(device.calls, ["claim", ("enroll", "left-thumb"), "enroll_stop", "release"])

    def test_enrollment_retry_guides_without_advancing(self):
        session = self.session(FakeDevice())
        session.enroll("left-thumb")
        session.enroll_status("enroll-finger-not-centered", False)
        self.assertEqual(self.events[-1], {"event": "progress", "stage": 0, "stages": 4, "message": "Centre your finger on the sensor", "retry": True})

    def test_duplicate_finger_fails_enrollment(self):
        device = FakeDevice()
        session = self.session(device)
        session.enroll("left-thumb")
        session.enroll_status("enroll-duplicate", True)
        self.assertEqual(self.events[-1], {"event": "done", "ok": False, "error": "This finger is already enrolled.", "finger": "left-thumb"})
        self.assertFalse(device.claimed)

    def test_unknown_finger_is_rejected(self):
        device = FakeDevice()
        self.session(device).enroll("left-toe")
        self.assertEqual(self.events[-1]["ok"], False)
        self.assertEqual(device.calls, [])

    def test_declined_authentication_is_reported(self):
        device = FakeDevice()

        def refuse(finger):
            raise fingerprint.DeviceError("PermissionDenied")
        device.enroll_start = refuse
        self.session(device).enroll("left-thumb")
        self.assertEqual(self.events[-1]["error"], "Authentication was cancelled.")
        self.assertFalse(device.claimed)

    def test_test_scan_names_the_matching_finger(self):
        session = self.session(FakeDevice(["right-index-finger"]))
        session.verify()
        session.verify_finger_selected("right-index-finger")
        session.verify_status("verify-match", True)
        self.assertEqual(self.events[-1], {"event": "done", "ok": True, "error": "", "finger": "right-index-finger"})

    def test_test_scan_without_finger_name_still_succeeds(self):
        session = self.session(FakeDevice(["right-index-finger"]))
        session.verify()
        session.verify_finger_selected("any")
        session.verify_status("verify-match", True)
        self.assertEqual(self.events[-1]["finger"], "")

    def test_test_scan_reports_no_match(self):
        session = self.session(FakeDevice(["right-index-finger"]))
        session.verify()
        session.verify_status("verify-no-match", True)
        self.assertEqual(self.events[-1], {"event": "done", "ok": False, "error": "Not recognised. Try another finger.", "finger": ""})

    def test_delete_removes_finger_and_reports_status(self):
        device = FakeDevice(["left-thumb", "right-thumb"])
        self.session(device).delete("left-thumb")
        self.assertEqual(self.events[-2]["fingers"], ["right-thumb"])
        self.assertEqual(self.events[-1], {"event": "done", "ok": True, "error": "", "finger": "left-thumb"})
        self.assertEqual(device.calls, ["claim", ("delete", "left-thumb"), "release"])

    def test_cancel_stops_enrollment_and_releases(self):
        device = FakeDevice()
        session = self.session(device)
        session.enroll("left-thumb")
        session.cancel()
        self.assertEqual(device.calls[-2:], ["enroll_stop", "release"])
        self.assertEqual(self.events[-1], {"event": "done", "ok": False, "error": "Cancelled.", "finger": "left-thumb"})


if __name__ == "__main__":
    unittest.main()

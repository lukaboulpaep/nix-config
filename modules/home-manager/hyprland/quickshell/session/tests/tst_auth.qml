import QtQuick
import QtTest
import "../AuthModel.js" as Auth

TestCase {
    name: "AuthModel"

    function failScan(state) {
        return Auth.fingerprintMessage(state, "Failed to match fingerprint", true);
    }

    function test_listens_for_fingerprint_and_password_together() {
        const state = Auth.initial(true);
        compare(state.fingerprint, "listening");
        compare(Auth.hint(state), "Touch the sensor or type your password");
    }

    function test_without_fingerprint_only_asks_for_password() {
        const state = Auth.initial(false);
        compare(state.fingerprint, "off");
        compare(Auth.hint(state), "Type your password");
    }

    function test_failed_scan_reports_error_and_keeps_listening() {
        const state = Auth.fingerprintEnded(failScan(Auth.initial(true)), false);
        compare(state.fingerprint, "listening");
        compare(state.error, "Fingerprint not recognised");
        compare(state.unlocked, false);
    }

    function test_fingerprint_can_be_retried_after_many_failed_scans() {
        let state = Auth.initial(true);
        for (let round = 0; round < 5; round++)
            state = Auth.fingerprintEnded(failScan(state), false);
        compare(state.fingerprint, "listening");
        compare(Auth.hint(state), "Touch the sensor or type your password");
    }

    function test_timeout_without_scans_keeps_listening() {
        const timedOut = Auth.fingerprintMessage(Auth.initial(true), "Verification timed out", false);
        const state = Auth.fingerprintEnded(timedOut, false);
        compare(state.fingerprint, "listening");
        compare(state.error, "");
    }

    function test_matching_fingerprint_unlocks() {
        compare(Auth.fingerprintEnded(Auth.initial(true), true).unlocked, true);
    }

    function test_correct_password_unlocks() {
        const checking = Auth.passwordSubmitted(Auth.initial(true));
        compare(checking.checkingPassword, true);
        compare(Auth.passwordEnded(checking, true).unlocked, true);
    }

    function test_wrong_password_reports_error_and_allows_retry() {
        const state = Auth.passwordEnded(Auth.passwordSubmitted(Auth.initial(false)), false);
        compare(state.checkingPassword, false);
        compare(state.error, "Wrong password");
        compare(state.unlocked, false);
    }

    function test_new_attempt_clears_previous_error() {
        const failed = Auth.passwordEnded(Auth.passwordSubmitted(Auth.initial(false)), false);
        compare(Auth.passwordSubmitted(failed).error, "");
    }

    function test_fingerprint_found_after_start_begins_listening() {
        const checking = Auth.passwordSubmitted(Auth.initial(false));
        const state = Auth.fingerprintFound(checking);
        compare(state.fingerprint, "listening");
        compare(state.checkingPassword, true);
    }

    function test_fingerprint_ending_without_any_scan_falls_back_to_password() {
        const state = Auth.fingerprintEnded(Auth.initial(true), false);
        compare(state.fingerprint, "off");
        compare(Auth.hint(state), "Type your password");
    }

    function test_listening_continues_after_several_timeouts() {
        let state = Auth.initial(true);
        for (let round = 0; round < 3; round++)
            state = Auth.fingerprintEnded(Auth.fingerprintMessage(state, "Verification timed out", false), false);
        compare(state.fingerprint, "listening");
    }

    function test_fingerprint_hardware_loss_falls_back_to_password() {
        const state = Auth.fingerprintUnavailable(Auth.initial(true));
        compare(state.fingerprint, "off");
        compare(Auth.hint(state), "Type your password");
    }
}

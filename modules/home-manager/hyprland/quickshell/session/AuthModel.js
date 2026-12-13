.pragma library

function initial(fingerprintAvailable) {
    return {
        fingerprint: fingerprintAvailable ? "listening" : "off",
        fingerprintResponded: false,
        checkingPassword: false,
        unlocked: false,
        error: ""
    };
}

function update(state, changes) {
    return Object.assign({}, state, changes);
}

function fingerprintMessage(state, text, isError) {
    if (/timed out/i.test(text))
        return update(state, {
            fingerprintResponded: true
        });
    if (!isError || !/failed to match/i.test(text))
        return state;
    return update(state, {
        fingerprintResponded: true,
        error: "Fingerprint not recognised"
    });
}

function fingerprintEnded(state, success) {
    if (success)
        return update(state, {
            unlocked: true,
            error: ""
        });
    if (state.fingerprint !== "listening")
        return state;
    return update(state, {
        fingerprint: state.fingerprintResponded ? "listening" : "off",
        fingerprintResponded: false
    });
}

function fingerprintFound(state) {
    return update(state, {
        fingerprint: "listening"
    });
}

function fingerprintUnavailable(state) {
    return update(state, {
        fingerprint: "off"
    });
}

function passwordSubmitted(state) {
    return update(state, {
        checkingPassword: true,
        error: ""
    });
}

function passwordEnded(state, success) {
    return update(state, {
        checkingPassword: false,
        unlocked: success,
        error: success ? "" : "Wrong password"
    });
}

function hint(state) {
    if (state.checkingPassword)
        return "Checking…";
    return state.fingerprint === "listening" ? "Touch the sensor or type your password" : "Type your password";
}

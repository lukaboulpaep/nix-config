#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/clipboard-expiry.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"
cat > "$work/bin/wl-paste" <<'STUB'
#!/usr/bin/env bash
cat "$CLIPBOARD_TYPES"
STUB
cat > "$work/bin/wl-copy" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "$CLIPBOARD_LOG"
STUB
chmod +x "$work/bin/"*
export PATH="$work/bin:$PATH" XDG_RUNTIME_DIR="$work/run" CLIPBOARD_EXPIRY_SECONDS=1
export CLIPBOARD_TYPES="$work/types" CLIPBOARD_LOG="$work/log"
failures=0

copy() {
    printf '%s\n' "$@" > "$CLIPBOARD_TYPES"
    echo secret | bash -euo pipefail "$script"
}

check() {
    local name=$1 expected=$2 actual
    actual=$(cat "$CLIPBOARD_LOG" 2>/dev/null || true)
    if [[ "$actual" == "$expected" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: expected '$expected', got '$actual'"
        failures=$((failures + 1))
    fi
    rm -f "$CLIPBOARD_LOG"
}

copy text/plain vicinae/concealed
sleep 1.5
check "clears a concealed copy after the delay" "--clear"

copy text/plain x-kde-passwordManagerHint
sleep 1.5
check "clears a password manager copy after the delay" "--clear"

copy text/plain vicinae/concealed
copy text/plain
sleep 1.5
check "keeps a newer copy" ""

copy text/plain
sleep 1.5
check "keeps an ordinary copy" ""

exit "$failures"

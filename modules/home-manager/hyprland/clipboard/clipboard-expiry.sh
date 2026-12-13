# Runs from `wl-paste --watch` on every clipboard change, with the copy on stdin.
cat > /dev/null

state_dir="${XDG_RUNTIME_DIR:?}/clipboard-expiry"
mkdir -p "$state_dir"
token="$(date +%s%N)-$$"
printf '%s\n' "$token" > "$state_dir/latest"

types=$(wl-paste --list-types 2>/dev/null || true)
if grep -qxE 'vicinae/concealed|x-kde-passwordManagerHint' <<< "$types"; then
    (
        sleep "${CLIPBOARD_EXPIRY_SECONDS:-30}"
        if [[ "$(cat "$state_dir/latest")" == "$token" ]]; then
            wl-copy --clear
        fi
    ) < /dev/null > /dev/null 2>&1 &
    disown
fi

# Claude Code hook: send a desktop notification tagged with the agent's tmux
# session and tab. Skip it when the focused window already shows that tab.
message=$(jq -r '.message // empty')
message=${message:-Finished}
hints=()

if [[ -n ${TMUX_PANE:-} ]]; then
    IFS=$'\t' read -r session window < <(
        tmux display-message -p -t "$TMUX_PANE" $'#{session_name}\t#{window_index}'
    )
    focused=$(hyprctl activewindow -j 2>/dev/null | jq -r '.title // empty' || true)
    if [[ $focused == "$session · $window · "* ]]; then
        exit 0
    fi
    hints=(--hint "string:x-tmux-session:$session" --hint "int:x-tmux-window:$window")
fi

notify-send --app-name Claude "${hints[@]}" "$message"

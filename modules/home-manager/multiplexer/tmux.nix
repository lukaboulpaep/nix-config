{
  config,
  lib,
  pkgs,
  ...
}:
let
  keymap = import ./keymap.nix;
  theme = import ../../../lib/theme.nix;

  barColors = palette: {
    bg = palette.background;
    fg = palette.foreground;
    accent = palette.accent;
    surface = palette.selection;
    muted = builtins.elemAt palette.ansi 8;
    outline = palette.outline;
  };
  # Ghostty's light theme uses the deeper frame colour as its background.
  lightBar = barColors (theme.palettes.light // { background = theme.palettes.light.frame; });
  darkBar = barColors theme.palettes.dark;
  setBarColors =
    colors:
    lib.concatStringsSep "; " (lib.mapAttrsToList (name: value: "set -g @${name} '${value}'") colors);

  # Nerd Font half circles that round off the ends of a pill.
  leftCap = builtins.fromJSON ''"\ue0b6"'';
  rightCap = builtins.fromJSON ''"\ue0b4"'';

  # Conditionals split on commas, so each style gets its own #[...] block.
  pill =
    color: text:
    "#[fg=#{@${color}}]#[bg=default]${leftCap}#[bg=#{@${color}}]#[fg=#{@bg}]#[bold] ${text} #[nobold]#[bg=default]#[fg=#{@${color}}]${rightCap}";
  zoomed = "#{?window_zoomed_flag, 󰊓,}";

  icon = code: builtins.fromJSON ''"\u${code}"'';
  commandIcons = {
    nvim = icon "e7c5";
    claude = icon "273b";
    lazygit = icon "e702";
    git = icon "e702";
  };
  shells = "zsh|bash|sh|fish";
  tabName =
    lib.foldr
      (
        command: fallback:
        "#{?#{==:#{pane_current_command},${command}},${commandIcons.${command}} ${command},${fallback}}"
      )
      "#{?#{m/r:^(${shells})$,#{pane_current_command}},${icon "f489"} #{b:pane_current_path},#{pane_current_command}}"
      (builtins.attrNames commandIcons);
  tmux = config.programs.tmux.package;
  worktreePick = import ./worktree.nix { inherit pkgs; };

  # Ghostty sends a private escape sequence per binding; tmux maps each to a user key.
  sequence = escape: index: "${escape}[${toString (1000 + index)}~";
  ghosttyKeys = {
    "[" = "bracket_left";
    "]" = "bracket_right";
  };
  ghosttyKey =
    binding:
    lib.concatStringsSep "+" (
      [ "super" ] ++ binding.mods ++ [ ghosttyKeys.${binding.key} or binding.key ]
    );

  tmuxWorktree = pkgs.writeShellApplication {
    name = "tmux-worktree";
    runtimeInputs = [
      tmux
      worktreePick
    ];
    text = ''
      selection=$(git-worktree-pick) || exit 0
      name=''${selection%%$'\t'*}
      path=''${selection#*$'\t'}

      while IFS=$'\t' read -r id worktree; do
        if [[ $worktree == "$path" ]]; then
          exec tmux select-window -t "$id"
        fi
      done < <(tmux list-windows -F $'#{window_id}\t#{@worktree}')

      id=$(tmux new-window -P -F '#{window_id}' -n "$name" -c "$path")
      tmux set-option -w -t "$id" @worktree "$path"
    '';
  };

  tmuxAttach = pkgs.writeShellApplication {
    name = "tmux-attach";
    runtimeInputs = [ tmux ];
    text = ''
      # Ghostty stops each window's systemd scope on close, killing everything
      # started inside it. Start the server in its own scope so sessions survive.
      if ! tmux has-session 2>/dev/null; then
        systemd-run --user --scope --quiet --collect tmux new-session -d
      fi

      while read -r -u 3 attached name; do
        if [[ $attached == 0 ]]; then
          exec tmux attach-session -t "$name"
        fi
      done 3< <(tmux list-sessions -F '#{session_attached} #{session_name}' 2>/dev/null || true)
      exec tmux new-session
    '';
  };
in
{
  home.packages = [ tmuxWorktree ];

  # Ghostty and the tmux server read their config only at startup or on request.
  # Reload both together so the shortcut sequences they share stay in step.
  home.activation.reloadTerminal = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if ${lib.getExe tmux} has-session 2>/dev/null; then
      run ${lib.getExe tmux} source-file ${config.xdg.configHome}/tmux/tmux.conf
    fi
    run ${pkgs.procps}/bin/pkill --signal USR2 --require-handler --uid "$(id -u)" \
      --exact 'ghostty|\.ghostty-wrappe' || true
  '';

  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    baseIndex = 1;
    escapeTime = 0;
    historyLimit = 50000;
    keyMode = "vi";
    mouse = true;
    focusEvents = true;
    extraConfig = ''
      set -ga terminal-features ',xterm-ghostty:RGB:clipboard:extkeys'
      set -s extended-keys on
      set -s extended-keys-format csi-u
      set -g set-clipboard on
      set -g detach-on-destroy off
      set -g renumber-windows on
      # Desktop notifications match this title to tell which tab is on screen.
      set -g set-titles on
      set -g set-titles-string '#S · #I · #W'
      set -g automatic-rename-format '${tabName}'

      if-shell '[ "$(desktop-theme get 2>/dev/null)" = light ]' { ${setBarColors lightBar} } { ${setBarColors darkBar} }
      set-hook -g client-light-theme { ${setBarColors lightBar}; refresh-client -S }
      set-hook -g client-dark-theme { ${setBarColors darkBar}; refresh-client -S }

      set -g status 2
      set -g status-position top
      set -g status-format[1] ""
      set -g status-interval 1
      set -g status-style 'bg=default,fg=#{@muted}'
      set -g status-left-length 40
      set -g status-right-length 80
      set -g status-left '${pill "accent" "#S"} '
      set -g window-status-separator ' '
      set -g window-status-format '#[fg=#{@muted}] #I #[fg=#{@fg}]#W${zoomed} '
      set -g window-status-current-format '#[fg=#{@surface}]${leftCap}#[bg=#{@surface},fg=#{@accent},bold]#I #[fg=#{@fg}]#W${zoomed}#[bg=default,fg=#{@surface},nobold]${rightCap}'
      set -g status-right '#{?#{==:#{client_key_table},resize},${pill "accent" "RESIZE"} ,}#{?pane_in_mode,${pill "accent" "COPY"} ,}#[fg=#{@muted}] #{b:pane_current_path}'

      set -g pane-border-style 'fg=#{@outline}'
      set -g pane-active-border-style 'fg=#{@accent}'
      set -g popup-border-style 'fg=#{@accent}'
      set -g popup-border-lines rounded
      set -g message-style 'bg=#{@surface},fg=#{@fg}'
      set -g message-command-style 'bg=#{@surface},fg=#{@fg}'
      set -g mode-style 'bg=#{@surface},fg=#{@fg}'

      bind -T copy-mode-vi v send -X begin-selection
      bind -T copy-mode-vi y send -X copy-selection-and-cancel

      ${lib.concatImapStringsSep "\n" (index: binding: ''
        set -s user-keys[${toString index}] "${sequence "\\e" index}"
        bind -n User${toString index} ${binding.tmux}'') keymap.bindings}

      ${lib.concatMapStringsSep "\n" (
        step: "bind -T resize ${step.key} { ${step.tmux}; switch-client -T resize }"
      ) keymap.resizeMode}
      ${lib.concatMapStringsSep "\n"
        (key: "bind -T resize ${key} { switch-client -T root; refresh-client -S }")
        [
          "Escape"
          "Enter"
          "q"
        ]
      }
    '';
  };

  programs.ghostty.settings = {
    command = lib.getExe tmuxAttach;
    keybind = lib.imap1 (
      index: binding: "${ghosttyKey binding}=text:${sequence "\\x1b" index}"
    ) keymap.bindings;
  };
}

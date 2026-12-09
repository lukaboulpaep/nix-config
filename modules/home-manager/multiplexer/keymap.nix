# Shared terminal keymap: tmux on Linux (sent by Ghostty), Rex on macOS.
# Keys use the super modifier, which is Cmd on macOS.
let
  directions = [
    {
      key = "h";
      name = "left";
      tmuxFlag = "-L";
      tmuxSplit = "-hb";
    }
    {
      key = "j";
      name = "down";
      tmuxFlag = "-D";
      tmuxSplit = "-v";
    }
    {
      key = "k";
      name = "up";
      tmuxFlag = "-U";
      tmuxSplit = "-vb";
    }
    {
      key = "l";
      name = "right";
      tmuxFlag = "-R";
      tmuxSplit = "-h";
    }
  ];
  tmuxEdge = {
    left = "left";
    down = "bottom";
    up = "top";
    right = "right";
  };
  forDirections = f: map f directions;
  bind = mods: key: tmux: rex: {
    inherit
      mods
      key
      tmux
      rex
      ;
  };
in
{
  bindings =
    forDirections (
      d:
      bind [ ] d.key "select-pane ${d.tmuxFlag}" {
        action = "pane.focus";
        args.direction = d.name;
      }
    )
    ++ forDirections (
      d:
      bind [ "shift" ] d.key
        "if -F '#{pane_at_${tmuxEdge.${d.name}}}' '' \"swap-pane -d -t '{${d.name}-of}'\""
        {
          action = "pane.move";
          args.direction = d.name;
        }
    )
    ++ forDirections (
      d:
      bind [ "alt" ] d.key "split-window ${d.tmuxSplit} -c '#{pane_current_path}'" {
        action = "pane.split";
        args.direction = d.name;
      }
    )
    ++ [
      (bind [ ] "t" "new-window -c '#{pane_current_path}'" { action = "client.tab.new"; })
      (bind [ ] "[" "previous-window" { action = "client.tab.previous"; })
      (bind [ ] "]" "next-window" { action = "client.tab.next"; })
      (bind [ "shift" ] "n"
        "command-prompt -p 'New session:' { if -F '%1' { new-session -A -s '%1' -c '#{pane_current_path}' } { new-session -A -s '#{b:pane_current_path}' -c '#{pane_current_path}' } }"
        { action = "session.new"; }
      )
      (bind [ "shift" ] "r" "command-prompt -I '#S' -p 'Rename session:' { rename-session '%1' }" {
        action = "session.rename";
      })
      (bind [ ] "s" "choose-tree -Zs" { action = "session.switch"; })
      (bind [ ] "w" "kill-pane" { action = "pane.close"; })
      (bind [ ] "z" "resize-pane -Z" { action = "pane.zoom"; })
      (bind [ ] "y" "copy-mode" { action = "pane.copy_mode.enter"; })
      (bind [ ] "r" "{ switch-client -T resize; refresh-client -S }" {
        action = "client.mode.enter";
        args.name = "resize";
      })
      (bind [ ] "g" "display-popup -E -d '#{pane_current_path}' -w 60% -h 50% tmux-worktree" {
        action = "worktree";
      })
    ];

  resizeMode = forDirections (d: {
    inherit (d) key name;
    tmux = "resize-pane ${d.tmuxFlag} 5";
  });
}

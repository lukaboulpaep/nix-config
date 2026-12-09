{ lib, pkgs, ... }:
let
  keymap = import ./keymap.nix;
  worktreePick = import ./worktree.nix { inherit pkgs; };
  toLua = lib.generators.toLua { multiline = false; };

  rexWorktree = pkgs.writeShellApplication {
    name = "rex-worktree";
    runtimeInputs = [ worktreePick ];
    text = ''
      selection=$(git-worktree-pick) || exit 0
      name=''${selection%%$'\t'*}
      path=''${selection#*$'\t'}
      rex window focus "$name" 2>/dev/null || rex window new --cwd "$path" "$name"
    '';
  };

  rexKey = binding: lib.concatStringsSep "+" ([ "cmd" ] ++ binding.mods ++ [ binding.key ]);
  rexBind =
    key: rex:
    "rex.bind(${toLua key}, ${toLua rex.action}${
      lib.optionalString (rex ? args) ", ${toLua rex.args}"
    })";
in
{
  xdg.configFile."rex/init.lua".text = ''
    rex.action{
      name = "worktree",
      title = "Open Git Worktree",
      run = function(ctx)
        local terminal = rex.block.call("com.superlogical.terminal", "pwd", { block_id = ctx.block_id })
        rex.session.new_window{
          layout = rex.layout.block{
            flavor = "com.superlogical.terminal.shell",
            options = {
              cwd = terminal and terminal.pwd,
              command = { "${lib.getExe rexWorktree}" },
            },
          },
        }
      end,
    }

    rex.mode("resize", { exclusive = true })

    ${lib.concatMapStringsSep "\n" (binding: rexBind (rexKey binding) binding.rex) keymap.bindings}

    ${lib.concatMapStringsSep "\n" (
      step:
      rexBind "resize/${step.key}" {
        action = "pane.resize";
        args.direction = step.name;
      }
    ) keymap.resizeMode}
  '';
}

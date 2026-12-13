{
  config,
  lib,
  pkgs,
  ...
}:
let
  theme = import ../../../lib/theme.nix;
  toml = pkgs.formats.toml { };
  json = pkgs.formats.json { };

  themeFile =
    mode: palette:
    toml.generate "desktop-${mode}.toml" {
      meta = {
        name = "Desktop ${mode}";
        description = "Generated from lib/theme.nix";
        variant = mode;
        inherits = "vicinae-${mode}";
      };
      colors = {
        core = {
          inherit (palette) accent background foreground;
          accent_foreground = palette.background;
          secondary_background = palette.frame;
          border = palette.outline;
        };
        accents = {
          red = builtins.elemAt palette.ansi 1;
          green = builtins.elemAt palette.ansi 2;
          yellow = builtins.elemAt palette.ansi 3;
          orange = builtins.elemAt palette.ansi 11;
          blue = builtins.elemAt palette.ansi 4;
          magenta = builtins.elemAt palette.ansi 5;
          purple = builtins.elemAt palette.ansi 13;
          cyan = builtins.elemAt palette.ansi 6;
        };
        text = {
          muted = builtins.elemAt palette.ansi 8;
          placeholder = palette.outline;
          selection = {
            background = palette.selection;
            foreground = palette.foreground;
          };
        };
        input.border_focus = palette.accent;
        list.item.selection = {
          background = palette.selection;
          secondary_background = palette.selection;
        };
      };
    };

  settings = json.generate "vicinae-settings.json" {
    telemetry.system_info = false;
    close_on_focus_loss = true;
    pop_to_root_on_close = true;
    font.normal.family = theme.fonts.ui;
    launcher_window = {
      rounding = theme.geometry.windowRadius;
      client_side_decorations.border_width = theme.geometry.windowBorder;
      # Exclusive keyboard focus breaks mouse input in popups on Hyprland.
      layer_shell.keyboard_interactivity = "on_demand";
    };
    providers = {
      raycast-compat.enabled = false;
      core.entrypoints.store.enabled = false;
    }
    // config.desktop.vicinae.providers;
  };

  # Vicinae replaces whole sections when merging overrides, so one file holds
  # the static settings, the current theme, and the home folder's hidden entries.
  writeOverrides = pkgs.writeShellApplication {
    name = "vicinae-overrides";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.jq
    ];
    text = ''
      state_home="''${XDG_STATE_HOME:-$HOME/.local/state}"
      mode=${lib.escapeShellArg theme.defaultMode}
      if [[ -f "$state_home/desktop-theme/mode" ]]; then
        read -r mode < "$state_home/desktop-theme/mode"
      fi
      case "$mode" in light|dark) ;; *) mode=${lib.escapeShellArg theme.defaultMode} ;; esac

      mkdir -p "$state_home/vicinae"
      target="$state_home/vicinae/overrides.json"
      temporary_file=$(mktemp "$target.XXXXXX")
      trap 'rm -f "$temporary_file"' EXIT

      find "$HOME" -mindepth 1 -maxdepth 1 -name '.*' -print0 \
        | jq --raw-input --slurp \
          --arg theme "desktop-$mode" \
          --slurpfile settings ${settings} '
            ($settings[0]) * {
              theme: {
                light: { name: $theme },
                dark: { name: $theme }
              },
              providers: {
                files: {
                  preferences: {
                    excludedIndexingPaths: (split("\u0000") | map(select(. != "")))
                  }
                }
              }
            }' > "$temporary_file"
      mv "$temporary_file" "$target"
    '';
  };
in
{
  options.desktop.vicinae.providers = lib.mkOption {
    type = json.type;
    default = { };
    description = "Vicinae provider settings, such as extension preferences, keyed by provider id.";
  };

  config = {
    home.packages = [ pkgs.vicinae ];

    xdg.dataFile = lib.mapAttrs' (
      mode: palette:
      lib.nameValuePair "vicinae/themes/desktop-${mode}.toml" { source = themeFile mode palette; }
    ) theme.palettes;

    systemd.user.services.vicinae = {
      Unit.Description = "Vicinae launcher";
      Service = {
        Environment = [ "VICINAE_OVERRIDES=%S/vicinae/overrides.json" ];
        ExecStartPre = lib.getExe writeOverrides;
        ExecStart = "${lib.getExe pkgs.vicinae} server --replace";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    systemd.user.services.vicinae-theme = {
      Unit.Description = "Follow the desktop theme in Vicinae";
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe writeOverrides;
      };
    };

    systemd.user.paths.vicinae-theme = {
      Unit.Description = "Watch the desktop theme for Vicinae";
      Path.PathChanged = "%S/desktop-theme/mode";
      Install.WantedBy = [ "default.target" ];
    };
  };
}

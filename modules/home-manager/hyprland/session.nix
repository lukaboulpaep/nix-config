{
  config,
  lib,
  pkgs,
  ...
}:
let
  quickshellDirectory = "/etc/nixos/modules/home-manager/hyprland/quickshell";

  # A unit of its own keeps the lock alive when the bar restarts, and brings it back if it crashes.
  lock = pkgs.writeShellApplication {
    name = "desktop-lock";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      if systemctl --user --quiet is-active desktop-lock.service; then
        exit 0
      fi
      systemd-run --user --unit=desktop-lock --collect --quiet \
        --property=Restart=on-failure --property=RestartSec=1 \
        -- ${lib.getExe config.programs.quickshell.package} --path ${quickshellDirectory}/lock.qml \
        || systemctl --user --quiet is-active desktop-lock.service
    '';
  };

  mirrorGreeterState = pkgs.writeShellApplication {
    name = "desktop-greeter-state";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      state_home="''${XDG_STATE_HOME:-$HOME/.local/state}"
      target=/var/lib/desktop-greeter
      if [[ ! -w "$target" ]]; then
        exit 0
      fi
      for entry in desktop-theme/mode:mode desktop-theme/wallpaper:wallpaper desktop-keyboard/layout:layout; do
        source="$state_home/''${entry%%:*}"
        name="''${entry##*:}"
        if [[ -f "$source" ]]; then
          temporary=$(mktemp "$target/.$name.XXXXXX")
          cp "$source" "$temporary"
          chmod 0644 "$temporary"
          mv "$temporary" "$target/$name"
        fi
      done
    '';
  };
in
{
  home.packages = [ lock ];

  services.hypridle = {
    enable = true;
    settings.general = {
      lock_cmd = lib.getExe lock;
      before_sleep_cmd = lib.getExe lock;
      inhibit_sleep = 3;
    };
  };

  systemd.user.services.desktop-greeter-state = {
    Unit.Description = "Show the desktop's wallpaper, theme and keyboard layout on the login screen";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe mirrorGreeterState;
    };
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.paths.desktop-greeter-state = {
    Unit.Description = "Watch the desktop choices the login screen shows";
    Path.PathChanged = [
      "%S/desktop-theme/mode"
      "%S/desktop-theme/wallpaper"
      "%S/desktop-keyboard/layout"
    ];
    Install.WantedBy = [ "default.target" ];
  };
}

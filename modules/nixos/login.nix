{
  hostConfig,
  lib,
  pkgs,
  user,
  ...
}:
let
  theme = import ../../lib/theme.nix;
  keyboardLayouts = import ../../lib/keyboard-layouts.nix hostConfig;
  quickshellDirectory = "/etc/nixos/modules/home-manager/hyprland/quickshell";

  greeter = pkgs.writeShellApplication {
    name = "desktop-greeter";
    runtimeInputs = [
      pkgs.quickshell
      pkgs.hyprland
    ];
    text = ''
      quickshell --path ${quickshellDirectory}/greeter.qml || true
      hyprctl dispatch 'hl.dsp.exit()'
    '';
  };

  greeterConfig = pkgs.writeText "greeter-hyprland.lua" ''
    local hl = rawget(_G, "hl")
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
    hl.config({
        misc = {
            disable_hyprland_logo = true,
            disable_splash_rendering = true,
            background_color = ${builtins.toJSON theme.palettes.${theme.defaultMode}.background},
        },
        ecosystem = { no_update_news = true, no_donation_nag = true },
        input = {
            kb_layout = ${
              builtins.toJSON (lib.concatMapStringsSep "," (entry: entry.layout) keyboardLayouts)
            },
            kb_variant = ${
              builtins.toJSON (lib.concatMapStringsSep "," (entry: entry.variant) keyboardLayouts)
            },
        },
    })
    hl.bind("CTRL + space", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))
    hl.on("hyprland.start", function()
        hl.exec_cmd(${builtins.toJSON (lib.getExe greeter)})
    end)
  '';
in
{
  services.greetd = {
    enable = true;
    settings.default_session.command = "${pkgs.hyprland}/bin/start-hyprland -- --config ${greeterConfig}";
  };
  users.users.greeter = {
    home = "/var/lib/greeter";
    createHome = true;
  };

  environment.etc = {
    "desktop-session/tokens.json".text = builtins.toJSON theme;
    "desktop-session/layouts.json".text = builtins.toJSON keyboardLayouts;
    "desktop-session/profile.json".text = builtins.toJSON {
      user = user.name;
      name = user.fullName;
      avatar = "${../../assets/profile + "/${user.name}_compressed.jpg"}";
    };
  };

  # The greeter cannot read the home folder, so the session mirrors its choices here.
  systemd.tmpfiles.rules = [ "d /var/lib/desktop-greeter 0755 ${user.name} users -" ];

  # The first login unlocks the keyring that Proton Pass keeps its session in.
  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;

  security.pam.services.desktop-lock.fprintAuth = false;

  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };
}

{
  lib,
  pkgs,
  proton-pass,
  proton-pass-cli,
  ...
}:
let
  raycastExtension = pkgs.buildNpmPackage {
    name = "proton-pass";
    src =
      pkgs.fetchgit {
        url = "https://github.com/raycast/extensions";
        rev = "a299d0158b6eac70c85ac47ea2f7ba373ada5b66";
        sparseCheckout = [ "/extensions/proton-pass" ];
        hash = "sha256-N/aG9OapSlScIOhM+im2C45k52tnMxPRpNN3GVm05e4=";
      }
      + "/extensions/proton-pass";
    npmDepsHash = "sha256-CyhumkAyiIbPOMFLsGJBb56vthH0HarcsdRut6yByAU=";
    installPhase = ''
      runHook preInstall
      cp -r "$HOME/.config/raycast/extensions/proton-pass" $out
      runHook postInstall
    '';
  };
in
{
  home.packages = [
    proton-pass
    proton-pass-cli
  ];

  # The default kernel keyring is per login session, so Vicinae could not read a terminal login.
  home.sessionVariables.PROTON_PASS_LINUX_KEYRING = "dbus";
  systemd.user.sessionVariables.PROTON_PASS_LINUX_KEYRING = "dbus";

  programs.firefox.policies.ExtensionSettings."78272b6fa58f4a1abaac99321d503a20@proton.me" = {
    installation_mode = "force_installed";
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/proton-pass/latest.xpi";
  };

  xdg.dataFile."vicinae/extensions/proton-pass".source = raycastExtension;

  desktop.vicinae.providers."@izyuumi/proton-pass".preferences.cliPath = lib.getExe proton-pass-cli;
}

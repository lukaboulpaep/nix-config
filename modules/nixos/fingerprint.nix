{
  config,
  hostConfig,
  lib,
  pkgs,
  ...
}:
lib.mkIf (hostConfig.fingerprint or false) {
  services.fprintd.enable = true;

  security.pam.services = {
    greetd.fprintAuth = false;
    login.fprintAuth = false;
    desktop-lock-fingerprint.text = ''
      auth required ${config.services.fprintd.package}/lib/security/pam_fprintd.so max-tries=1 timeout=30
      account required pam_permit.so
    '';
  };

  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "desktop-fingerprint";
      runtimeInputs = [ (pkgs.python3.withPackages (p: [ p.pygobject3 ])) ];
      text = ''
        exec python3 /etc/nixos/modules/home-manager/hyprland/quickshell/fingerprint/fingerprint.py "$@"
      '';
    })
  ];
}

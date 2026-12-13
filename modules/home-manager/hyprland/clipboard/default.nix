{ lib, pkgs, ... }:
let
  expireSecrets = pkgs.writeShellApplication {
    name = "clipboard-expiry";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.wl-clipboard
    ];
    text = builtins.readFile ./clipboard-expiry.sh;
  };
in
{
  systemd.user.services.clipboard-expiry = {
    Unit.Description = "Clear copied passwords from the clipboard after 30 seconds";
    Service = {
      ExecStart = "${lib.getExe' pkgs.wl-clipboard "wl-paste"} --watch ${lib.getExe expireSecrets}";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
}

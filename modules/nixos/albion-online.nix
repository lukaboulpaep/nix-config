{ pkgs, ... }:
{
  nixpkgs.config.allowUnfreePackages = [
    "albion-online"
    "albion-online-launcher"
  ];
  environment.systemPackages = [ (pkgs.callPackage ../../pkgs/albion-online { }) ];
}

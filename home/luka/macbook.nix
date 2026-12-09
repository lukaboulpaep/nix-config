{ user, ... }:
{
  imports = [
    ./default.nix
    ../../modules/home-manager/multiplexer/rex.nix
  ];
  home.homeDirectory = "/Users/${user.name}";
}

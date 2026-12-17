{
  config,
  lib,
  user,
  ...
}:
{
  imports = [
    ./default.nix
    ../../modules/home-manager/hyprland/default.nix
    ../../modules/home-manager/ghostty.nix
    ../../modules/home-manager/multiplexer/tmux.nix
    ../../modules/home-manager/firefox.nix
    ../../modules/home-manager/proton-pass.nix
  ];
  home.homeDirectory = "/home/${user.name}";

  # GUI apps may inherit a session without SSH_AUTH_SOCK after a rebuild.
  programs.ssh.settings."github.com".IdentityAgent = "/run/user/%i/ssh-agent";

  home.sessionVariables.DOCKER_HOST = "unix://\${XDG_RUNTIME_DIR}/podman/podman.sock";
  systemd.user.sessionVariables.DOCKER_HOST = "unix://\${XDG_RUNTIME_DIR}/podman/podman.sock";

  # Adopt the existing profile so bookmarks, sessions and extensions stay put.
  programs.firefox.profiles.default.path = "aa52fdz5.default";
  programs.firefox.profiles.default.settings."toolkit.profiles.storeID" = "6acb618c";
  home.activation.backupFirefoxProfileRegistry = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    registry=${lib.escapeShellArg "${config.home.homeDirectory}/${config.programs.firefox.configPath}/profiles.ini"}
    if [[ -f "$registry" && ! -L "$registry" ]]; then
      run mv --backup=numbered "$registry" "$registry.before-home-manager"
    fi
  '';
}

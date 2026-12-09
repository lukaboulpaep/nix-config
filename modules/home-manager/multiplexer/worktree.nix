{ pkgs }:
pkgs.writeShellApplication {
  name = "git-worktree-pick";
  runtimeInputs = [
    pkgs.git
    pkgs.fzf
    pkgs.gawk
  ];
  text = builtins.readFile ./git-worktree-pick.sh;
}

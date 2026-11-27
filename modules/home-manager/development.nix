{
  claude-code,
  codex,
  pkgs,
  user,
  ...
}:
{
  home.packages = [
    codex
    pkgs.lazygit
  ];

  home.file.".codex/AGENTS.md".source = ./agents/AGENTS.md;

  programs.claude-code = {
    enable = true;
    package = claude-code;
    context = ./agents/AGENTS.md;
    skills = ./agents/skills;
    settings = {
      theme = "auto";
      attribution = {
        commit = "";
        pr = "";
      };
      sandbox = {
        enabled = true;
        autoAllowBashIfSandboxed = true;
        allowUnsandboxedCommands = true;
      };
      permissions = {
        # TODO: add blockWritesOutsideWorkingDirectories once Claude Code is at
        # v2.1.314 or later.
        blockReadsOutsideWorkingDirectories = true;
        ask = [
          "Bash(git push *)"
        ];
      };
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = user.fullName;
        email = user.email;
      };
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
      fetch.prune = true;
      pull.ff = "only";
    };
  };
}

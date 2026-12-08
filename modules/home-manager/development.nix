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
          "Bash(terraform apply *)"
          "Bash(terraform destroy *)"
          "Bash(terraform import *)"
          "Bash(gh issue create *)"
          "Bash(gh issue close *)"
          "Bash(gh issue reopen *)"
          "Bash(gh issue edit *)"
          "Bash(gh issue delete *)"
          "Bash(gh issue comment *)"
          "Bash(gh pr create *)"
          "Bash(gh pr merge *)"
          "Bash(gh pr close *)"
          "Bash(gh pr reopen *)"
          "Bash(gh pr edit *)"
          "Bash(gh pr review *)"
          "Bash(gh pr comment *)"
          "Bash(gh release create *)"
          "Bash(gh release delete *)"
          "Bash(gh repo create *)"
          "Bash(gh repo delete *)"
          "Bash(gh repo fork *)"
          "Bash(gh run rerun *)"
          "Bash(gh run cancel *)"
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

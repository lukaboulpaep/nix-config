{
  claude-code,
  config,
  lib,
  mattpocock-skills,
  pkgs,
  user,
  ...
}:
{
  home.packages = [
    pkgs.lazygit
  ];

  programs.claude-code = {
    enable = true;
    package = claude-code;
    context = ./agents/AGENTS.md;
    skills = {
      commit = ./agents/skills/commit;
    }
    // lib.genAttrs [
      "code-review"
      "codebase-design"
      "diagnosing-bugs"
      "domain-modeling"
      "grill-with-docs"
      "implement"
      "implement-spec"
      "improve-codebase-architecture"
      "pr"
      "prototype"
      "research"
      "setup-matt-pocock-skills"
      "tdd"
      "to-spec"
      "to-tickets"
      "wayfinder"
    ] (name: "${mattpocock-skills}/skills/engineering/${name}")
    // lib.genAttrs [
      "grill-me"
      "grilling"
      "handoff"
      "teach"
      "to-questionnaire"
    ] (name: "${mattpocock-skills}/skills/productivity/${name}");
    settings = {
      theme = "auto";
      feedbackDrafts = "off";
      feedbackSurveyRate = 0;
      env.GIT_CONFIG_GLOBAL = "${config.xdg.configFile."git/config".source}";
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
        blockReadsOutsideWorkingDirectories = true;
        blockWritesOutsideWorkingDirectories = true;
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

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config = {
      global.hide_env_diff = true;
      whitelist.prefix = [
        "/etc/nixos"
        "${config.home.homeDirectory}/Documents"
      ];
    };
  };

  programs.git = {
    enable = true;
    ignores = [
      ".direnv/"
      ".envrc.local"
      "**/.claude/.cc-writes/"
    ];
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

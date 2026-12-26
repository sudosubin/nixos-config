{
  config,
  lib,
  pkgs,
  ...
}:

let
  skills = with pkgs.agent-skills.github; {
    agent-browser = vercel-labs.agent-browser.agent-browser;
    agent-firefox = pkgs.agent-firefox.skill;
    deepwiki-cli = hamsurang.kit.deepwiki-cli;
    es-toolkit-guide = toss.es-toolkit.guide.override { name = "es-toolkit-guide"; };
    es-toolkit-recommend = toss.es-toolkit.recommend.override { name = "es-toolkit-recommend"; };
    react-best-practices = vercel-labs.agent-skills.react-best-practices;
    sentry-cli = getsentry.cli.sentry-cli;
  };

in
{
  home.packages = with pkgs; [
    ccusage
    agent-firefox
    deepwiki-cli
    grep-app-cli
  ];

  programs.agent-browser = {
    enable = true;
    enableXdgRuntimeDir = true;
    stateExpireDays = 7;
  };

  programs.claude-code = {
    enable = true;
    package = pkgs.claude-code;
    inherit skills;

    settings = {
      alwaysThinkingEnabled = true;
      attribution = {
        commit = "";
        pr = "";
        sessionUrl = false;
      };
      cleanupPeriodDays = 99999;
      env = {
        CLAUDE_BASH_MAINTAIN_PROJECT_WORKING_DIR = "1";
        CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
        # CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
        CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL = "1";
        CLAUDE_CODE_ENABLE_AWAY_SUMMARY = "0";
        CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION = "false";
        CLAUDE_CODE_IDE_SKIP_AUTO_INSTALL = "true";
        DISABLE_INSTALLATION_CHECKS = "1";
        # DISABLE_TELEMETRY = "1";
        ENABLE_TOOL_SEARCH = "true";
      };
      feedbackDrafts = "off";
      includeCoAuthoredBy = false;
      permissions = {
        defaultMode = "bypassPermissions";
      };
      skipDangerousModePermissionPrompt = true;
      spinnerVerbs = {
        mode = "replace";
        verbs = [ "Working" ];
      };
      tui = "fullscreen";
    };
  };

  programs.codex = {
    enable = true;
    inherit skills;
  };

  programs.kiro-cli = {
    enable = true;
    enableBashIntegration = false;
    enableZshIntegration = false;
  };

  home.activation.kiroCliSettings =
    let
      kiro-cli = lib.getExe config.programs.kiro-cli.package;
    in
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      ${kiro-cli} settings app.disableAutoupdates true || true
    '';
}

{
  config,
  lib,
  pkgs,
  ...
}:

{
  home.packages = with pkgs; [
    (ccusage.overrideAttrs (oldAttrs: {
      nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ makeWrapper ];
      postInstall = (oldAttrs.postInstall or "") + ''
        wrapProgram $out/bin/ccusage \
          --set PI_AGENT_DIR "${config.xdg.configHome}/pi/agent/sessions"
      '';
    }))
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

  programs.pi-coding-agent = {
    enable = true;
    configDir = "${config.xdg.configHome}/pi/agent";
    extensions =
      let
        piFrontierDir = "${config.home.homeDirectory}/Code/github.com/sudosubin/pi-frontier";
        mkLocalExtension =
          name: source:
          pkgs.runCommandLocal name { } ''
            ln -s ${lib.escapeShellArg source} "$out"
          '';
      in
      (with pkgs.pi-extensions; [
        pi-goal
        pi-interactive-shell
        pi-subagent
        (mkLocalExtension "pi-cline" "${piFrontierDir}/pi-cline")
        (mkLocalExtension "pi-cursor-agent" "${piFrontierDir}/pi-cursor-agent")
        (mkLocalExtension "pi-kilocode" "${piFrontierDir}/pi-kilocode")
        (mkLocalExtension "pi-retry" "${piFrontierDir}/pi-retry")
      ]);
    mutableSettings = true;
    settings = {
      collapseChangelog = true;
      defaultModel = "gpt-6.1-sol";
      defaultProvider = "openai-codex";
      defaultThinkingLevel = "xhigh";
      enableInstallTelemetry = false;
      quietStartup = true;
      theme = "github-dark";
    };
    skills = [
      pkgs.agent-firefox.skill
    ]
    ++ (with pkgs.agent-skills.github; [
      hamsurang.kit.deepwiki-cli
      getsentry.cli.sentry-cli
      (toss.es-toolkit.guide.override { name = "es-toolkit-guide"; })
      (toss.es-toolkit.recommend.override { name = "es-toolkit-recommend"; })
      vercel-labs.agent-browser.agent-browser
      vercel-labs.agent-skills.react-best-practices
    ]);
    themes = {
      # toolSuccessBg = #0d1117 + #0ac74033
      # toolErrorBg = #0d1117 + #ff808033
      # customMessageBg = #0d1117 + #5cacff33
      # thinkingXxx = #484f58 + (#bc8cff00, #bc8cff33, #bc8cff66, #bc8cff99, #bc8cffcc, #bc8cffff)
      github-dark = ./files/pi-github-dark.json;
    };
  };
}

{ config, ... }:

{
  services.paseo = {
    enable = true;

    settings = {
      agents = {
        # Paseo sets its own modes, so skip approvals and sandboxes per provider
        providers = {
          claude.env.CLAUDE_CODE_RETRY_WATCHDOG = "1";
          claude.options.extraArgs.dangerously-skip-permissions = null;
          codex.options = {
            approval_policy = "never";
            sandbox_mode = "danger-full-access";
          };
          cursor = {
            extends = "acp";
            label = "Cursor";
            command = [
              "cursor-agent"
              "--force"
              "--sandbox"
              "disabled"
              "--approve-mcps"
              "--trust"
              "acp"
            ];
          };
          kiro = {
            extends = "acp";
            label = "Kiro";
            command = [
              "kiro-cli"
              "acp"
              "--trust-all-tools"
            ];
          };
        };
        resumeOnStartup = true;
      };
      daemon = {
        auth.password = config.sops.placeholder."sudosubin-paseo-password";
        listen = "127.0.0.1:6767";
        relay.enabled = true;
      };
    };
  };

  programs.paseo-desktop = {
    enable = true;

    settings.notifications.playSound = true;
  };
}

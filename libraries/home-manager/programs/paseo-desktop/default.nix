{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.paseo-desktop;
  settings = lib.filterAttrsRecursive (_: value: value != null) cfg.settings;

  mkSetting =
    type: description:
    lib.mkOption {
      type = lib.types.nullOr type;
      default = null;
      inherit description;
    };

in
{
  options.programs.paseo-desktop = {
    enable = lib.mkEnableOption "Paseo desktop";

    package = lib.mkPackageOption pkgs "paseo-desktop" { };

    # Appearance and other interface settings only live in the browser storage of the app
    settings = {
      daemon = {
        keepRunningAfterQuit = mkSetting lib.types.bool "Keep the daemon started by the app running after quit";
        manageBuiltInDaemon = mkSetting lib.types.bool "Connect to the local daemon, starting it when it is not running";
      };

      notifications.playSound = mkSetting lib.types.bool "Play a sound for notifications";

      releaseChannel = mkSetting (lib.types.enum [
        "stable"
        "nightly"
      ]) "Release channel for updates";

      updates.mode = mkSetting (lib.types.enum [
        "automatic"
        "notify"
        "off"
      ]) "How to install updates";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "programs.paseo-desktop" pkgs lib.platforms.darwin)
    ];

    home.packages = [ cfg.package ];

    home.activation.paseoDesktopSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      lib.hm.generators.mkImpureConfigMerger {
        inherit pkgs;
        format = "json";
        empty = "{}";
        jqOperation = "$dynamic * $static";
        path = "${config.home.homeDirectory}/Library/Application Support/Paseo/desktop-settings.json";
        staticSettings = (pkgs.formats.json { }).generate "paseo-desktop-settings.json" {
          version = 1;
          inherit settings;
          # Without this, the app resets keepRunningAfterQuit once
          migrations.daemonStopOnQuitDefaultApplied = true;
        };
      }
    );
  };
}

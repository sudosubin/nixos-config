{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.paseo;
  jsonFormat = pkgs.formats.json { };
  paseo = lib.getExe cfg.package;

  # The daemon refuses to start on an invalid config, and silently drops unknown provider keys
  settingsFile =
    pkgs.runCommandLocal "paseo-settings.json"
      {
        nativeBuildInputs = [ pkgs.jq ];
        source = jsonFormat.generate "paseo-settings.json" cfg.settings;
        # Stands in for sops placeholders, as `daemon.auth.password` only accepts a bcrypt hash
        secret = "$2b$10$" + lib.strings.replicate 53 "x";
      }
      ''
        export HOME="$PWD"
        sed "s/<SOPS:[^>]*>/$secret/g" "$source" > config.json
        ${paseo} daemon config get --home . --json > parsed.json
        jq --null-input --raw-output --slurpfile source config.json --slurpfile parsed parsed.json '
          [$source[0] | paths] - [$parsed[0].value | paths]
          | if . == [] then empty else "Unsupported settings: \(map(map(tostring) | join(".")) | join(", "))\n" | halt_error end
        '
        cp "$source" "$out"
      '';

  # Paseo writes to config.json itself, so merge into it and drop what is no longer declared
  configure = lib.getExe (
    pkgs.writeShellApplication {
      name = "paseo-configure";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.jq
      ];
      text = ''
        umask 077
        settings=${lib.escapeShellArg config.sops.templates."paseo-settings.json".path}
        target=${lib.escapeShellArg "${cfg.home}/config.json"}
        state=${lib.escapeShellArg "${config.xdg.stateHome}/paseo/settings-paths.json"}

        mkdir -p "$(dirname "$target")" "$(dirname "$state")"
        [[ -s "$target" ]] || echo '{}' > "$target"
        [[ -s "$state" ]] || echo '[]' > "$state"

        result="$(jq --slurpfile settings "$settings" --slurpfile previous "$state" '
          def prune($path): if $path != [] and getpath($path) == {} then delpaths([$path]) | prune($path[:-1]) else . end;

          ($settings[0] | [paths(type != "object") | select(all(type == "string"))]) as $paths
          | reduce ($previous[0] - $paths)[] as $path (.; (delpaths([$path]) | prune($path[:-1]))? // .)
          | { config: (. * $settings[0]), $paths }
        ' "$target")"

        merged="$(mktemp "$target.XXXXXX")"
        jq .config <<< "$result" > "$merged"
        mv "$merged" "$target"
        jq .paths <<< "$result" > "$state"
      '';
    }
  );

in
{
  options.services.paseo = {
    enable = lib.mkEnableOption "the Paseo daemon";

    package = lib.mkPackageOption pkgs "paseo" { };

    home = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/.paseo";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/.paseo"'';
      description = "Directory for the daemon state (PASEO_HOME)";
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example.PASEO_PLUGIN_REGISTRY = "https://plugins.example.com";
      description = ''
        Environment variables for the daemon and its agents. Variables that
        override `settings` also keep them from being reloaded.
      '';
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Extra packages available to the daemon and its agents";
    };

    settings = lib.mkOption {
      inherit (jsonFormat) type;
      default = { };
      example = lib.literalExpression ''
        {
          daemon.auth.password = config.sops.placeholder.paseo-password;
          agents.resumeOnStartup = true;
        }
      '';
      description = ''
        Settings merged into {file}`config.json`, validated by Paseo at build
        time. Use `config.sops.placeholder` for secrets.
        See <https://paseo.sh/docs/reference/configuration#configjson>.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "services.paseo" pkgs lib.platforms.darwin)
    ];

    # Paseo enables the relay when an existing config.json leaves it out
    services.paseo.settings.daemon.relay.enabled = lib.mkDefault false;

    home.packages = [ cfg.package ];
    home.sessionVariables.PASEO_HOME = cfg.home;

    sops.templates."paseo-settings.json".file = settingsFile;

    launchd.agents.paseo = {
      enable = true;
      config = {
        ProgramArguments = [
          (lib.getExe (
            pkgs.writeShellScriptBin "paseo-daemon" ''
              ${configure} && exec ${paseo} daemon run
            ''
          ))
        ];
        EnvironmentVariables = {
          PASEO_HOME = cfg.home;
          PATH = lib.concatStringsSep ":" (
            map (package: "${lib.getBin package}/bin") cfg.extraPackages
            ++ [
              "${config.home.profileDirectory}/bin"
              "/run/current-system/sw/bin"
              "/nix/var/nix/profiles/default/bin"
              "/usr/local/bin"
              "/usr/bin"
              "/bin"
              "/usr/sbin"
              "/sbin"
            ]
          );
        }
        // cfg.environment;
        RunAtLoad = true;
        KeepAlive.SuccessfulExit = false;
        ProcessType = "Interactive";
        StandardOutPath = "${config.xdg.cacheHome}/paseo.log";
        StandardErrorPath = "${config.xdg.cacheHome}/paseo.log";
      };
    };

    # Reload instead of restarting, which would interrupt running agents
    home.activation.paseoReload =
      lib.hm.dag.entryAfter
        [
          "setupLaunchAgents"
          "sops-nix"
        ]
        ''
          run ${configure}
          run ${paseo} daemon reload --home ${lib.escapeShellArg cfg.home} || true
        '';
  };
}

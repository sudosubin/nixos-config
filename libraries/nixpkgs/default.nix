{
  inputs,
  lib,
  ...
}:

{
  nixpkgs.overlays = [
    inputs.agents-nix.overlays.default
    inputs.firefox-addons.overlays.default
    inputs.nix-vscode-extensions.overlays.default
    (final: prev: {
      atuin = prev.atuin.overrideAttrs (attrs: {
        patches = (attrs.patches or [ ]) ++ [
          ./patches/atuin-isolate-resume-tests.patch
          ./patches/atuin-redaction-initialization.patch
        ];
        dontUseCargoParallelTests = true;
      });
    })
    (final: prev: {
      bash-language-server = prev.bash-language-server.overrideAttrs (attrs: {
        postInstall = (attrs.postInstall or "") + ''
          wrapProgram $out/bin/bash-language-server \
            --suffix PATH : ${lib.makeBinPath [ prev.shfmt ]}
        '';
      });
    })
    # Fix: https://github.com/rafaelmardojai/firefox-gnome-theme/issues/1136
    (final: prev: {
      firefox-gnome-theme =
        if lib.versionOlder prev.firefox-gnome-theme.version "158" then
          prev.firefox-gnome-theme.overrideAttrs (oldAttrs: {
            version = "157.1-unstable-2026-10-19";
            src = prev.fetchFromGitHub {
              owner = "rafaelmardojai";
              repo = "firefox-gnome-theme";
              rev = "fdc1af075073f93dc63e43b28a499b2251bcfcc2";
              hash = "sha256-0M5/QfbfHwI7gP+q6IGdidxl5caGXMaEalNj2E2Rxyg=";
            };
          })
        else
          prev.firefox-gnome-theme;
    })
    # Fix: https://github.com/NixOS/nixpkgs/issues/594855
    (final: prev: {
      haskellPackages = prev.haskellPackages.override {
        overrides = f: p: {
          language-docker = prev.haskell.lib.doJailbreak p.language-docker;
          spdx = prev.haskell.lib.doJailbreak p.spdx;
        };
      };
    })
    (final: prev: {
      open-vsx = prev.open-vsx // {
        pkief = prev.open-vsx.pkief // {
          material-icon-theme = final.callPackage ./programs/open-vsx/pkief/material-icon-theme {
            inherit (prev) open-vsx;
          };
        };
      };
    })
    (final: prev: {
      python3Packages = prev.python3Packages.overrideScope (
        f: p: {
          pyobjc-framework-UniformTypeIdentifiers =
            f.callPackage ./programs/python/pyobjc-framework-uniformtypeidentifiers
              { };
          # Fix: https://github.com/NixOS/nixpkgs/issues/563742
          pywebview = p.pywebview.overridePythonAttrs (
            attrs:
            lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
              # The cocoa backend does not use Qt.
              dependencies = lib.subtractLists [ p.pyside6 p.qtpy ] attrs.dependencies ++ [
                f.pyobjc-framework-UniformTypeIdentifiers
              ];
              meta = attrs.meta // {
                broken = false;
              };
            }
          );
          sqlit-provider-querypie = f.callPackage ./programs/python/sqlit-provider-querypie { };
          sqlit-provider-redis = f.callPackage ./programs/python/sqlit-provider-redis { };
          toml-fmt-common = f.callPackage ./programs/python/toml-fmt-common { };
        }
      );
    })
    (final: prev: {
      sqlit-tui = prev.sqlit-tui.overridePythonAttrs (attrs: {
        patches = (attrs.patches or [ ]) ++ [ ./patches/sqlit-tui-sort-connections.patch ];
        dependencies =
          (attrs.dependencies or [ ])
          ++ (with final.python3Packages; [
            pymysql
            sqlit-provider-querypie
            sqlit-provider-redis
          ]);
        disabledTestPaths = (attrs.disabledTestPaths or [ ]) ++ [ "tests/ui" ];
        disabledTests = builtins.filter (test: test != "tests/ui/") (attrs.disabledTests or [ ]);
      });
    })
    (final: prev: {
      wtp = prev.wtp.overrideAttrs (attrs: {
        nativeBuildInputs = (attrs.nativeBuildInputs or [ ]) ++ [ prev.installShellFiles ];
        postInstall = (attrs.postInstall or "") + ''
          installShellCompletion --cmd wtp \
            --bash <($out/bin/wtp completion bash) \
            --fish <($out/bin/wtp completion fish) \
            --zsh <($out/bin/wtp completion zsh)
        '';
      });
    })
    # Fix: https://github.com/asmvik/yabai/issues/2799
    (
      final: prev:
      lib.optionalAttrs prev.stdenvNoCC.hostPlatform.isDarwin {
        yabai = prev.yabai.overrideAttrs (oldAttrs: {
          version = "7.1.25-unstable-2026-11-11";
          src = prev.fetchFromGitHub {
            owner = "asmvik";
            repo = "yabai";
            rev = "b2dc8b4c892d74738a6e865d73048ed2dc3c9ed1";
            hash = "sha256-Nx/zAWis8ZRE/8gkzbE02//zCCGVtMxqhBrV3ikJ+xs=";
          };
          postPatch = builtins.replaceStrings [ " -Wl,-no_uuid" ] [ "" ] oldAttrs.postPatch;
          doInstallCheck = false;
        });
      }
    )
    (final: prev: {
      inherit (final.callPackages ./build-support/swift { })
        buildSwiftPackage
        swiftAppBundleHook
        swiftpmSetupHook
        ;
    })
    (final: prev: {
      agent-firefox = final.callPackage ./programs/agent-firefox { };
      agent-slack = final.callPackage ./programs/agent-slack { };
      amazon-ember = final.callPackage ./programs/fonts/amazon-ember { };
      clop = final.callPackage ./programs/clop { };
      damn-my-slow-kt = final.callPackage ./programs/damn-my-slow-kt { };
      deepwiki-cli = final.callPackage ./programs/deepwiki-cli { };
      deskpad = final.callPackage ./programs/deskpad { };
      figma-agent = final.callPackage ./programs/figma-agent { };
      firefox-addons = prev.firefox-addons // {
        agent-firefox = final.callPackage ./programs/firefox-addons/agent-firefox { };
        always-in-container = final.callPackage ./programs/firefox-addons/always-in-container { };
        trancyfordesktop = final.callPackage ./programs/firefox-addons/trancyfordesktop { };
      };
      gh-attach = final.callPackage ./programs/gh-attach { };
      git-spr = final.callPackage ./programs/git-spr { };
      grep-app-cli = final.callPackage ./programs/grep-app-cli { };
      grok-bot = final.callPackage ./programs/grok-bot { };
      hammerspoon2 = final.callPackage ./programs/hammerspoon2 { };
      kotlin-lsp = final.callPackage ./programs/kotlin-lsp { };
      kotlin-lsp-wrapper = final.callPackage ./programs/kotlin-lsp-wrapper { };
      kt-speed-client = final.callPackage ./programs/kt-speed-client { };
      linear-cli = final.callPackage ./programs/linear-cli { };
      material-icon-theme = final.callPackage ./programs/material-icon-theme { };
      music-decoy = final.callPackage ./programs/music-decoy { };
      nanum-square = final.callPackage ./programs/fonts/nanum-square { };
      nanum-square-round = final.callPackage ./programs/fonts/nanum-square-round { };
      nix-activate = final.callPackage ./programs/nix-activate { };
      ntn = final.callPackage ./programs/ntn { };
      pi-extensions = final.callPackage ./programs/pi-extensions { };
      pravka = final.callPackage ./programs/pravka { };
      pyproject-fmt = final.callPackage ./programs/pyproject-fmt { };
      querypie-cli = final.callPackage ./programs/querypie-cli { };
      s-core-dream = final.callPackage ./programs/fonts/s-core-dream { };
      sentry = final.callPackage ./programs/sentry { };
      snapzy = final.callPackage ./programs/snapzy { };
      sqlitx = final.callPackage ./programs/sqlitx { };
      zpl-open = final.callPackage ./programs/zpl-open { };
    })
  ];

  nixpkgs.config.allowUnfreePredicate = (
    pkg:
    builtins.elem (lib.getName pkg) [
      # pkgs
      "1password"
      "1password-cli"
      "apple_cursor"
      "claude-code"
      "cursor-cli"
      "firefox-bin"
      "firefox-bin-unwrapped"
      "grok-bot"
      "homerow"
      "ijhttp"
      "kiro"
      "kiro-cli"
      "kiro-cli-unwrapped"
      "kt-speed-client"
      "ngrok"
      "orbstack"
      "postman"
      "sentry"
      "slack"
      "spotify"
      "vscode-extension-anthropic-claude-code"
      # pkgs.firefox-addons
      "onepassword-password-manager"
    ]
  );

  nixpkgs.config.permittedInsecurePackages = [
    "figma-linux-0.10.0"
  ];
}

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
        patches = (attrs.patches or [ ]) ++ [ ./patches/atuin-redaction-initialization.patch ];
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
            version = "157.1-unstable-2026-12-21";
            src = prev.fetchFromGitHub {
              owner = "rafaelmardojai";
              repo = "firefox-gnome-theme";
              rev = "3df2f8e4ada03d45f98ddd8cdc7e818a20f9af6b";
              hash = "sha256-ASOzp9iZumxqkUZW3Ta2ElA0Xj2LDvLdviU5fm6rTlM=";
            };
          })
        else
          prev.firefox-gnome-theme;
    })
    # undmg cannot read the APFS disk image
    (final: prev: {
      grok-bot = prev.grok-bot.override { undmg = final._7zz; };
    })
    # lldb 23 signs with `xcrun codesign`, which its darwin build does not provide
    (
      final: prev:
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        lldb = final.lldb_22;
      }
    )
    # Fix: https://github.com/NixOS/nixpkgs/pull/606829
    (final: prev: {
      nixd = prev.nixd.override { llvmPackages = final.llvmPackages_21; };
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
      });
    })
    # clang 23 rejects the pointer types in the bundled cairo
    (
      final: prev:
      lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
        wezterm = prev.wezterm.overrideAttrs (attrs: {
          env = (attrs.env or { }) // {
            NIX_CFLAGS_COMPILE = "-Wno-error=incompatible-pointer-types";
          };
        });
      }
    )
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
          version = "7.1.25-unstable-2026-12-03";
          src = prev.fetchFromGitHub {
            owner = "asmvik";
            repo = "yabai";
            rev = "b96339d1f8c2bbb45387154da830e96c987a116c";
            hash = "sha256-1/mI43/LfrhZnpi4IFuZPjKvYQFOJ7fwADxEbFlqcjw=";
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
      rscode = final.callPackage ./programs/rscode { };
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
}

{ config, pkgs, ... }:

let
  extensions = pkgs.forVSCodeVersion config.programs.rscode.package.vscodeVersion;
in
{
  programs.rscode = {
    enable = true;
    profiles.default = {
      extensions =
        (with extensions.open-vsx; [
          adguard.adblock
          anthropic.claude-code
          arcanis.vscode-zipfs
          astral-sh.ty
          biomejs.biome
          bradlc.vscode-tailwindcss
          bufbuild.vscode-buf
          charliermarsh.ruff
          davidanson.vscode-markdownlint
          dbaeumer.vscode-eslint
          denoland.vscode-deno
          esbenp.prettier-vscode
          foxundermoon.shell-format
          fwcd.kotlin
          github.github-vscode-theme
          golang.go
          graphql.vscode-graphql
          graphql.vscode-graphql-syntax
          hashicorp.terraform
          jnoortheen.nix-ide
          ms-pyright.pyright
          ms-python.python
          oxc.oxc-vscode
          pkief.material-product-icons
          prisma.prisma
          redhat.java
          redhat.vscode-yaml
          samuelcolvin.jinjahtml
          shardulm94.trailing-spaces
          tamasfe.even-better-toml
          teticio.python-envy
          timonwong.shellcheck
          usernamehw.errorlens
          yoavbls.pretty-ts-errors
          yzhang.markdown-all-in-one
        ])
        ++ [
          extensions.open-vsx-release.eamodio.gitlens
          extensions.vscode-marketplace.bierner.markdown-preview-github-styles
          pkgs.vscode-extensions.rust-lang.rust-analyzer
          (pkgs.open-vsx.pkief.material-icon-theme.override {
            settings = {
              hidesExplorerArrows = true;
              files.associations."*.gotmpl" = "template";
            };
          })
        ];
      userSettings = ./files/settings.json;
    };
  };

  home.shellAliases.code = "rscode";
}

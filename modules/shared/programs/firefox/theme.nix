{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  firefox = config.programs.firefox;
  chrome = "${firefox.profilesPath}/${firefox.profiles.default.path}/chrome";
  theme = "${pkgs.firefox-gnome-theme}/share/firefox-gnome-theme";
  contentTheme = if isDarwin then "firefox-gnome-theme" else theme;
  content = config.home.file."${chrome}/userContent.css".source;

in
{
  programs.firefox.profiles.default = {
    settings = {
      "browser.uidensity" = 0;
      "gnomeTheme.activeTabContrast" = true;
      "gnomeTheme.normalWidthTabs" = true;
      "svg.context-properties.content.enabled" = true;
      "widget.gtk.rounded-bottom-corners.enabled" = true;
    };

    userChrome = ''
      @import "${theme}/userChrome.css";
      ${builtins.readFile ./files/userChrome.css}
    '';

    userContent = ''
      @import "${contentTheme}/userContent.css";
    '';
  };

  # https://github.com/nix-community/home-manager/pull/7074
  # https://github.com/nix-community/home-manager/pull/9921
  home = lib.mkIf isDarwin {
    file."${chrome}/userContent.css".enable = false;

    activation.installFirefoxTheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      installFirefoxTheme() (
        cd "$1"
        dir=${contentTheme}
        previous="$dir/.hm-userContent.css"

        if [[ -L "$dir" || -L "$previous" || ( -e "$dir" && ! -f "$previous" ) ]]; then
          echo "Refusing to replace unmanaged Firefox theme: $PWD/$dir" >&2
          exit 1
        fi
        if [[ -L userContent.css ]] || { [[ -e userContent.css ]] && ! cmp -s userContent.css "$previous"; }; then
          echo "Refusing to replace unmanaged Firefox stylesheet: $PWD/userContent.css" >&2
          exit 1
        fi

        mkdir -p "$dir"
        ${lib.getExe pkgs.rsync} -rLc --chmod=Du+w --delete ${theme}/theme ${theme}/userContent.css "$dir/"
        install -C -m 644 ${content} userContent.css
        install -C -m 644 ${content} "$previous"
      )
      run installFirefoxTheme "$HOME"/${lib.escapeShellArg chrome}
    '';
  };
}

{
  lib,
  pkgs,
  ...
}:

{
  programs.firefox = {
    enable = true;
    nativeMessagingHosts = [ pkgs.agent-firefox ];

    policies = {
      DisableFirefoxScreenshots = true;
      DisableFirefoxStudies = true;
      DisableTelemetry = true;
      DisplayBookmarksToolbar = "newtab";
      DisplayMenuBar = "never";
      DisablePocket = true;
      DontCheckDefaultBrowser = true;
      EnableTrackingProtection = {
        Value = true;
        Locked = true;
        Cryptomining = true;
        Fingerprinting = true;
        EmailTracking = true;
      };
      FirefoxHome = {
        SponsoredStories = false;
        SponsoredTopSites = false;
        Stories = false;
      };
      GenerativeAI.Enabled = false;
      SearchBar = "unified";
      SearchEngines.Remove = [ "Perplexity" ];
      SitePolicies = [
        {
          Match = [
            "notion.com"
            "notion.so"
          ];
          Policies.DisableServiceWorkers = true;
        }
      ];
    };

    profiles.default = rec {
      containersForce = true;
      containers = {
        "sudosubin@gmail.com" = {
          id = 1;
          color = "toolbar";
          icon = "fingerprint";
        };
        "elvin@daangn.com" = {
          id = 2;
          color = "orange";
          icon = "briefcase";
        };
        "ausg.awskrug@gmail.com" = {
          id = 3;
          color = "purple";
          icon = "food";
        };
        "awskrug.event@gmail.com" = {
          id = 4;
          color = "turquoise";
          icon = "food";
        };
        "sudosubin@python.or.kr" = {
          id = 5;
          color = "blue";
          icon = "chill";
        };
        "gdg.campuskorea@gmail.com" = {
          id = 6;
          color = "red";
          icon = "gift";
        };
        "mashup.node@gmail.com" = {
          id = 7;
          color = "purple";
          icon = "tree";
        };
        "recruit.mashup@gmail.com" = {
          id = 8;
          color = "purple";
          icon = "tree";
        };
        "sudosubin@naver.com" = {
          id = 9;
          color = "green";
          icon = "cart";
        };
        "team.mino16@gmail.com" = {
          id = 10;
          color = "purple";
          icon = "tree";
        };
      };
      extensions = {
        force = true;
        packages = with pkgs.firefox-addons; [
          agent-firefox
          always-in-container
          multi-account-containers
          onepassword-password-manager
          react-devtools
          trancyfordesktop
          ublock-origin
        ];
        settings = with pkgs.firefox-addons; {
          "${multi-account-containers.addonId}" = {
            settings = lib.listToAttrs (
              lib.lists.imap0 (i: _: {
                name = "open_container_${toString i}";
                value = "firefox-container-${toString (i + 1)}";
              }) (lib.lists.sortOn (c: c.id) (lib.attrValues containers))
            );
          };
          "${ublock-origin.addonId}" = {
            settings = {
              force = true;
              selectedFilterLists = [
                "user-filters"
                "ublock-filters"
                "ublock-badware"
                "ublock-privacy"
                "ublock-quick-fixes"
                "ublock-unbreak"
                "easylist"
                "adguard-generic"
                "adguard-spyware"
                "adguard-spyware-url"
                "adguard-cookies"
                "ublock-cookies-adguard"
                "KOR-1"
              ];
              user-filters = lib.strings.concatLines [
                "||accounts.google.com/gsi/*$xhr,script,3p"
                "github.com##.copilotPreview__container"
              ];
            };
          };
        };
      };
      search = {
        default = "google";
        force = true;
        order = [ "google" ];
        engines = {
          bing.metaData.hidden = true;
          ddg.metaData.hidden = true;
          wikipedia.metaData.hidden = true;
        };
      };
      settings = {
        "browser.toolbars.bookmarks.visibility" = "never";
        "browser.search.suggest.enabled" = false;
        "browser.uiCustomization.state" = builtins.toJSON {
          "placements" = {
            "widget-overflow-fixed-list" = [ ];
            "unified-extensions-area" = [ "_testpilot-containers-browser-action" ];
            "nav-bar" = [
              "back-button"
              "forward-button"
              "vertical-spacer"
              "stop-reload-button"
              "urlbar-container"
              "save-to-pocket-button"
              "fxa-toolbar-menu-button"
              "downloads-button"
              "ublock0_raymondhill_net-browser-action"
              "_d634138d-c276-4fc8-924b-40a0ea21d284_-browser-action"
              "unified-extensions-button"
              "alltabs-button"
            ];
            "TabsToolbar" = [
              "tabbrowser-tabs"
              "alltabs-button"
            ];
            "vertical-tabs" = [ ];
            "PersonalToolbar" = [ ];
          };
          "seen" = [ ];
          "dirtyAreaCache" = [ ];
          "currentVersion" = 22;
        };
        "browser.uidensity" = 0;
        "extensions.autoDisableScopes" = 0;
        "extensions.update.autoUpdateDefault" = false;
        "extensions.update.enabled" = false;
        "gnomeTheme.activeTabContrast" = true;
        "gnomeTheme.normalWidthTabs" = true;
        "layout.spellcheckDefault" = 0;
        "svg.context-properties.content.enabled" = true;
        "widget.gtk.rounded-bottom-corners.enabled" = true;
      };
      userChrome = ''
        @import "${pkgs.firefox-gnome-theme}/share/firefox-gnome-theme/userChrome.css";
        ${builtins.readFile ./files/userChrome.css}
      '';
      userContent = ''
        @import "${pkgs.firefox-gnome-theme}/share/firefox-gnome-theme/userContent.css";
      '';
    };
  };
}

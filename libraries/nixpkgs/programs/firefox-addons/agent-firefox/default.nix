{ firefox-addons, lib }:

(firefox-addons.buildFirefoxXpiAddon {
  pname = "agent-firefox";
  version = "0.1.3";
  addonId = "agent-firefox@sudosubin.com";
  url = "https://addons.mozilla.org/firefox/downloads/file/5365263/agent_firefox-0.1.3.xpi";
  sha256 = "sha256-/Bq6F7NbfVvm7eZroWi+g+RpAomFavg0MzivYLBObKI=";
  meta = {
    description = "Let a trusted local agent use existing and new tabs in this Firefox profile and its containers";
    homepage = "https://github.com/sudosubin/agent-firefox";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}).overrideAttrs
  (attrs: {
    passthru = attrs.passthru // {
      updateScript = [
        ../update.sh
        "agent-firefox"
      ];
    };
  })

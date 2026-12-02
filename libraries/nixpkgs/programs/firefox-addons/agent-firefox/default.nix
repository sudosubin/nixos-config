{ firefox-addons, lib }:

(firefox-addons.buildFirefoxXpiAddon {
  pname = "agent-firefox";
  version = "0.1.1";
  addonId = "agent-firefox@sudosubin.com";
  url = "https://addons.mozilla.org/firefox/downloads/file/5336964/agent_firefox-0.1.1.xpi";
  sha256 = "sha256-yxNevZVFH/42u3JyrQLD/CKV0BsyEGzPOwhLSbi5uY4=";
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

{
  fetchFromGitHub,
  jq,
  lib,
  makeBinaryWrapper,
  nix-update-script,
  rustPlatform,
  stdenvNoCC,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "agent-firefox";
  version = "0.1.3";

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "agent-firefox";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1x+s+JnuUZSaC7TOFr2W5IJlB4yG6SjFN27xEo0umE4=";
  };

  cargoHash = "sha256-HHtmLIFxE9XSVKcnzjqNbfMRnFM78V0vBfswWgHv4lY=";

  nativeBuildInputs = [
    jq
    makeBinaryWrapper
  ];

  cargoBuildFlags = [
    "--bin"
    "agent-firefox"
  ];

  # Registers the native host declaratively, replacing `agent-firefox install`
  postInstall = ''
    makeBinaryWrapper $out/bin/agent-firefox $out/libexec/agent-firefox-native \
      --add-flags --internal-native

    host=$(jq -er .HOST_NAME contracts/constants.json)
    mkdir -p $out/lib/mozilla/native-messaging-hosts
    jq '{
      name: .HOST_NAME,
      description: "agent-firefox local CLI bridge",
      path: $path,
      type: "stdio",
      allowed_extensions: [.ADDON_ID]
    }' --arg path "$out/libexec/agent-firefox-native" contracts/constants.json \
      > "$out/lib/mozilla/native-messaging-hosts/$host.json"
  '';

  passthru = {
    skill = stdenvNoCC.mkDerivation {
      pname = "agent-firefox";
      inherit (finalAttrs) version src;

      dontBuild = true;

      installPhase = ''
        runHook preInstall
        cp -r skills/agent-firefox $out
        runHook postInstall
      '';

      meta = finalAttrs.meta // {
        description = "Agent skill for agent-firefox";
        platforms = lib.platforms.all;
      };
    };

    updateScript = nix-update-script { };
  };

  meta = {
    description = "Let an AI agent operate tabs in your own Firefox profile and containers";
    homepage = "https://github.com/sudosubin/agent-firefox";
    changelog = "https://github.com/sudosubin/agent-firefox/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    mainProgram = "agent-firefox";
    platforms = lib.platforms.unix;
  };
})

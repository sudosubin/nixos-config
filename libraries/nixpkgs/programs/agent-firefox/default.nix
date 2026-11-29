{
  fetchFromGitHub,
  fetchPnpmDeps,
  jq,
  lib,
  makeBinaryWrapper,
  nix-update-script,
  nodejs_26,
  pnpm,
  pnpmConfigHook,
  rustPlatform,
  stdenvNoCC,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "agent-firefox";
  version = "0-unstable-2026-11-28";

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "agent-firefox";
    rev = "864b8823b2eafbee315017905a74d2d55d62f2f3";
    hash = "sha256-Q2BQNshJ+TKoP6MmnbqR+FmvqKDPSzdlW4/NsyMeMyA=";
  };

  cargoHash = "sha256-2cRFNpQeTWoo5uJjTP2ehbeaGzFKmtd2Dwo9c9xDQok=";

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
    jq -n \
      --arg name "$host" \
      --arg path "$out/libexec/agent-firefox-native" \
      --arg addon ${lib.escapeShellArg finalAttrs.passthru.extension.addonId} \
      '{
        name: $name,
        description: "agent-firefox local CLI bridge",
        path: $path,
        type: "stdio",
        allowed_extensions: [$addon]
      }' > "$out/lib/mozilla/native-messaging-hosts/$host.json"
  '';

  passthru = {
    extension = stdenvNoCC.mkDerivation {
      pname = "agent-firefox-extension";
      inherit (finalAttrs) version src;

      inherit (finalAttrs) pnpmDeps;
      inherit (finalAttrs.pnpmDeps) postPatch;

      nativeBuildInputs = [
        jq
        nodejs_26
        pnpm
        pnpmConfigHook
      ];

      buildPhase = ''
        runHook preBuild
        pnpm build-for-amo
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall

        test "$(jq -er .ADDON_ID contracts/constants.json)" = ${lib.escapeShellArg finalAttrs.passthru.extension.addonId}
        install -Dm644 packages/extension/dist/agent-firefox.xpi \
          "$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${finalAttrs.passthru.extension.addonId}.xpi"

        runHook postInstall
      '';

      passthru.addonId = "agent-firefox@sudosubin.com";

      meta = finalAttrs.meta // {
        description = "Firefox extension for agent-firefox";
        platforms = lib.platforms.all;
      };
    };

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

    updateScript = nix-update-script {
      extraArgs = [ "--version=branch" ];
    };
  };

  pnpmDeps = fetchPnpmDeps {
    pname = "agent-firefox-extension";
    inherit (finalAttrs) version src;
    inherit pnpm;
    postPatch = ''
      # Crates and the Rust toolchain come from rustPlatform, not from pnpm
      sed -i '/^cargo:$/,/^runtimeOnFail:/d' pnpm-workspace.yaml
      # nixpkgs pnpm 12.9 cannot parse this override selector (needs pnpm 12.18)
      sed -i '/typescript:peer/d' pnpm-workspace.yaml pnpm-lock.yaml
    '';
    fetcherVersion = 5;
    hash = "sha256-wKpOU8sZX9H2adGviMrRw/8Qi5TI/72jxEM1G6gSjdk=";
  };

  meta = {
    description = "Let an AI agent operate tabs in your own Firefox profile and containers";
    homepage = "https://github.com/sudosubin/agent-firefox";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    mainProgram = "agent-firefox";
    platforms = lib.platforms.unix;
  };
})

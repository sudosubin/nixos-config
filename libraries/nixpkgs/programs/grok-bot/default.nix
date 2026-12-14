{
  appimageTools,
  fetchurl,
  lib,
  makeWrapper,
  stdenvNoCC,
  _7zz,
}:

let
  mkDerivation =
    if stdenvNoCC.hostPlatform.isDarwin then stdenvNoCC.mkDerivation else appimageTools.wrapType2;
in
mkDerivation (
  finalAttrs:
  {
    pname = "grok-bot";
    version = "1.11.2";

    src = finalAttrs.passthru.sources.${stdenvNoCC.hostPlatform.system};

    passthru = {
      sources = {
        aarch64-darwin = fetchurl {
          url = "https://downloads.cursor.com/sand/stable/darwin-arm64/${finalAttrs.version}/Grok_Bot_${finalAttrs.version}.dmg";
          hash = "sha256-DJPNOrG/Rch715NPsF9eR5Q1TZVZKzIaMmZyXnjuloM=";
        };
        aarch64-linux = fetchurl {
          url = "https://downloads.cursor.com/grokbot/stable/fbd6f860e21a4bbff413c1768682f7b80d35cee2/linux/arm64/Grok_Bot_1.11.2.AppImage";
          hash = "sha256-zzgx67pldQbC8c/HVbCSt0hrX7FRnPRMbFBrzLf3MK0=";
        };
        x86_64-linux = fetchurl {
          url = "https://downloads.cursor.com/grokbot/stable/fbd6f860e21a4bbff413c1768682f7b80d35cee2/linux/x64/Grok_Bot_1.11.2.AppImage";
          hash = "sha256-mfpztEKzt8fyZ/c3oZdzkjkRUBcC7vex10jP/68lDV8=";
        };
      };
      updateScript = ./update.sh;
    };

    meta = {
      description = "AI teammates that work across your apps and tools";
      homepage = "https://x.ai/bot";
      license = lib.licenses.unfree;
      maintainers = with lib.maintainers; [ sudosubin ];
      mainProgram = "grok-bot";
      platforms = builtins.attrNames finalAttrs.passthru.sources;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  }
  // lib.optionalAttrs stdenvNoCC.hostPlatform.isDarwin {
    sourceRoot = ".";
    nativeBuildInputs = [
      _7zz
      makeWrapper
    ];

    dontFixup = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/Applications" "$out/bin"
      cp -R "Grok Bot.app" "$out/Applications/"
      makeWrapper "$out/Applications/Grok Bot.app/Contents/MacOS/Grok Bot" "$out/bin/grok-bot"

      runHook postInstall
    '';
  }
  // lib.optionalAttrs stdenvNoCC.hostPlatform.isLinux {
    extraInstallCommands =
      let
        contents = appimageTools.extract { inherit (finalAttrs) pname version src; };
      in
      ''
        install -Dm644 ${contents}/grok-bot.desktop "$out/share/applications/grok-bot.desktop"
        substituteInPlace "$out/share/applications/grok-bot.desktop" \
          --replace-fail 'Exec=AppRun' "Exec=$out/bin/grok-bot"
        cp -r ${contents}/usr/share/icons "$out/share/icons"
      '';
  }
)

{
  lib,
  stdenv,
  rustPackages_1_100,
  libghostty-vt,
  zig_0_17,
  bun,
  cmake,
  pkg-config,
  cctools,
  apple-sdk_26,
  darwinMinVersionHook,
  sqlite,
  oniguruma,
  openssl,
  zstd,
  alsa-lib,
  fontconfig,
  freetype,
  wayland,
  libx11,
  libxcb,
  libxkbcommon,
  dbus,
  webkitgtk_4_1,
  libsecret,
  src,
  version,
  vscode,
}:

let
  inherit (stdenv.hostPlatform) isDarwin isLinux;
in
assert libghostty-vt.version == "1.0.2";
rustPackages_1_100.rustPlatform.buildRustPackage {
  pname = "rscode-native";
  inherit src version;
  # Shaped text geometry from rokartur/rscode#1265 changes GPUI dependencies.
  cargoPatches = [ ./patches/gpui-text-geometry.patch ];
  patches = [
    ./patches/editor-text-geometry.patch
    ./patches/explorer-arrows.patch
    ./patches/extension-host-nls.patch
    ./patches/extension-host-process.patch
    # Editor navigation from rokartur/rscode#603 and #1363.
    ./patches/next-previous-editor.patch
    ./patches/status-bar-focus.patch
    ./patches/workbench-font.patch
  ];
  cargoRoot = "native";
  buildAndTestSubdir = "native";
  cargoHash = "sha256-ngtms2+5CF2UbrC8feNYolzCoK3U5ncgZVUvuzPuCcI=";
  cargoBuildFlags = [
    "--locked"
    "-p"
    "app"
  ];
  buildFeatures = lib.optional isDarwin "gpui_platform/runtime_shaders";
  doCheck = false;

  nativeBuildInputs = [
    bun
    cmake
    pkg-config
  ]
  ++ lib.optional isDarwin cctools.libtool;
  buildInputs = [
    sqlite
    oniguruma
    openssl
    zstd
  ]
  ++ lib.optionals isDarwin [
    apple-sdk_26
    (darwinMinVersionHook "13.0")
  ]
  ++ lib.optionals isLinux [
    alsa-lib
    fontconfig
    freetype
    wayland
    libx11
    libxcb
    libxkbcommon
    dbus
    webkitgtk_4_1
    libsecret
  ];

  env = {
    VSCODE_SRC = vscode;
    ZIG = lib.getExe zig_0_17;
    GHOSTTY_ZIG_SYSTEM_DIR = libghostty-vt.deps;
    CARGO_PROFILE_RELEASE_DEBUG = "false";
    CARGO_PROFILE_RELEASE_LTO = "thin";
    CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "8";
  };

  postPatch = ''
    # Apply the VS16 fix that libghostty-vt-sys skips for local sources.
    cp -R ${libghostty-vt.src} ghostty
    chmod -R u+w ghostty
    substituteInPlace ghostty/src/terminal/Terminal.zig \
      --replace-fail 'const emoji = prev_props.grapheme_break == .extended_pictographic;' \
        'const emoji = prev_props.grapheme_break == .extended_pictographic or prev_props.grapheme_break == .emoji_modifier_base;'
    substituteInPlace port/tools/package/app-files.ts \
      --replace-fail 'async function crateNotices(' 'export async function crateNotices('
  ''
  + lib.optionalString isDarwin ''
    # Use the bundled PNG for all Dock icons without Xcode's Icon Composer.
    substituteInPlace native/crates/app/build.rs --replace-fail 'render_app_icons();' ""
    sed -i 's|concat!(env!("OUT_DIR"), "/AppIcon[^"]*.png")|"../../../../port/AppIcon.png"|g' native/crates/app/src/app_icon.rs

    # Install the static archive and headers without the xcrun dylib link.
    substituteInPlace ghostty/build.zig \
      --replace-fail 'if (install_lib_vt) shared.install(b.getInstallStep());' "" \
      --replace-fail 'if (native_freestanding) {' 'if (native_freestanding or config.target.result.os.tag == .macos) {'
    substituteInPlace ghostty/src/build/libsystem_override.sh \
      --replace-fail '/usr/bin/xcrun ' '${cctools}/bin/'
  '';

  preBuild = ''
    export HOME="$TMPDIR" GHOSTTY_SOURCE_DIR="$PWD/ghostty"
  '';

  postInstall = ''
    bun -e 'import { crateNotices } from "./port/tools/package/app-files.ts";
      await Bun.write(process.env.out + "/share/notices.txt", await crateNotices("treesitter"))'
  '';
}

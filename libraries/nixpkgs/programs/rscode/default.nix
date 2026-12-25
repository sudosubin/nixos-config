{
  lib,
  stdenvNoCC,
  callPackage,
  fetchFromGitHub,
  bun,
  jq,
  rcodesign,
  libicns,
  wrapGAppsHook3,
  glib-networking,
  gtk3,
  curl,
  vulkan-loader,
  wayland,
}:

let
  inherit (stdenvNoCC.hostPlatform) isDarwin isLinux node;
  version = "1.151.0.5";
  vscodeVersion = lib.versions.pad 3 version;
  src = fetchFromGitHub {
    owner = "rokartur";
    repo = "rscode";
    rev = "fe776d60824291f2256f6fed7476b6682165ed00";
    hash = "sha256-i9qQsPZWg1bEHDz/QDPXWEbPnbqrvfLi4RY6O2j7fZM=";
  };
  vscode = fetchFromGitHub {
    owner = "microsoft";
    repo = "vscode";
    tag = vscodeVersion;
    hash = "sha256-qoab07xOqJYPA8OUUTD8/nuc67XXk2rbUr5X48epXbE=";
  };
  common = { inherit src version vscode; };
  native = callPackage ./native.nix common;
  resources = callPackage ./resources.nix (common // { inherit vscodeVersion; });

  plist = lib.generators.toPlist { escape = true; } {
    CFBundleIdentifier = "com.rokartur.rscode";
    CFBundleExecutable = "rscode";
    CFBundleName = "RSCode";
    CFBundleDisplayName = "RSCode";
    CFBundleIconFile = "AppIcon";
    CFBundleVersion = version;
    CFBundleShortVersionString = vscodeVersion;
    CFBundlePackageType = "APPL";
    CFBundleInfoDictionaryVersion = "6.0";
    CFBundleDocumentTypes = lib.singleton {
      CFBundleTypeName = "Text and folders";
      CFBundleTypeRole = "Editor";
      LSItemContentTypes = [
        "public.text"
        "public.source-code"
        "public.folder"
      ];
    };
    CFBundleURLTypes = lib.singleton {
      CFBundleTypeRole = "Viewer";
      CFBundleURLName = "RSCode";
      CFBundleURLSchemes = [ "rscode" ];
    };
    LSMinimumSystemVersion = "13.0";
    NSHighResolutionCapable = true;
    NSPrincipalClass = "NSApplication";
    NSMicrophoneUsageDescription = "RSCode needs access to the microphone.";
    NSCameraUsageDescription = "RSCode needs access to the camera.";
  };
in
stdenvNoCC.mkDerivation {
  pname = "rscode";
  inherit version src;
  passthru = {
    inherit
      native
      resources
      vscode
      vscodeVersion
      ;
    updateScript = ./update.sh;
  };
  dontUnpack = true;
  dontFixup = isDarwin;
  dontWrapGApps = true;

  nativeBuildInputs = [
    jq
  ]
  ++ lib.optionals isDarwin [
    rcodesign
    libicns
  ]
  ++ lib.optional isLinux wrapGAppsHook3;
  buildInputs = lib.optionals isLinux [
    gtk3
    glib-networking
  ];

  preInstall =
    if isDarwin then
      ''
        contents="$out/Applications/RSCode.app/Contents"
        bin="$contents/MacOS"
        app="$contents/Resources/app"
        cli="$app/bin/code"
        mkdir -p "$contents/Resources"
        install -m644 ${builtins.toFile "Info.plist" plist} "$contents/Info.plist"
        png2icns "$contents/Resources/AppIcon.icns" "$src/port/AppIcon.png"
      ''
    else
      ''
        bin="$out/lib/rscode"
        app="$bin/resources/app"
        cli="$bin/bin/rscode"
        install -Dm644 "$src/port/AppIcon.png" "$out/share/icons/hicolor/512x512/apps/rscode.png"
        mkdir -p "$out/share/applications"
        substitute ${vscode}/resources/linux/code.desktop "$out/share/applications/com.rokartur.rscode.desktop" \
          --replace-fail '@@NAME_LONG@@' RSCode --replace-fail '@@DESKTOP_NAME@@' com.rokartur.rscode \
          --replace-fail '@@NAME@@' rscode --replace-fail '@@EXEC@@' rscode --replace-fail '@@ICON@@' rscode
      '';

  installPhase = ''
    runHook preInstall
    install -Dm755 ${native}/bin/rscode "$bin/rscode"
    install -m755 ${bun}/bin/bun "$bin/bun"
    mkdir -p "$app" "$out/bin" "$(dirname "$cli")"
    cp -R ${resources}/. "$app/"
    chmod -R u+w "$app"
    cat ${native}/share/notices.txt >> "$app/ThirdPartyNotices.txt"

    substitute ${vscode}/resources/${node.platform}/bin/code.sh "$cli" \
      --replace-fail '@@APPNAME@@' rscode \
      --replace-quiet '@@NAME@@' rscode --replace-quiet '@@PRODNAME@@' RSCode
    chmod +x "$cli"
    ln -s "$cli" "$out/bin/rscode"
    runHook postInstall
  '';

  postInstall = lib.optionalString isDarwin ''
    rcodesign sign "$out/Applications/RSCode.app"
  '';

  postFixup = lib.optionalString isLinux ''
    wrapGApp "$out/lib/rscode/rscode" \
      --suffix PATH : ${lib.makeBinPath [ curl ]} \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          vulkan-loader
          wayland
        ]
      }
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME="$TMPDIR/rscode-test"
    mkdir -p "$HOME"
    "$out/bin/rscode" --version | grep -Fx '${version}'
    "$out/bin/rscode" --list-extensions
    test -s "$app/extensions/typescript-language-features/out/tsrs.js"
    (cd "$app" && "$bin/bun" ${./check-extensions.mjs} "$src" ${vscode})
    "$app"/node_modules/@vscode/ripgrep-universal/bin/*/rg --version
    jq -e '.version == "${vscodeVersion}" and .updateUrl == null' "$app/product.json"
    runHook postInstallCheck
  '';

  meta = {
    description = "Native Rust editor with a VS Code extension host";
    homepage = "https://github.com/rokartur/rscode";
    license = lib.licenses.asl20;
    mainProgram = "rscode";
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
    maintainers = [ lib.maintainers.sudosubin ];
  };
}

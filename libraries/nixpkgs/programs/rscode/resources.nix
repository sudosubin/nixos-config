{
  lib,
  stdenv,
  fetchurl,
  fetchPnpmDeps,
  pnpm_12,
  pnpmConfigHook,
  nodejs_24,
  node-gyp,
  bun,
  python3,
  jq,
  unzip,
  ripgrep,
  krb5,
  autoPatchelfHook,
  src,
  vscode,
  version,
  vscodeVersion,
}:

let
  inherit (stdenv.hostPlatform) isLinux node;
  target = "${node.platform}-${node.arch}";
  tsrsTarget = target + lib.optionalString isLinux "-gnu";
  tsrsName = "${tsrsTarget}-7.1.0.tgz";
  tsrsHashes = {
    darwin-arm64 = "sha512-n+Wyajwi6dKXjlyUS7Qh3LVUbJTgUEi1y6C+/s0hMt+zzq/E5F0gtqC8WhUHbxhJeYFR7XFD3TzZVO/hC6n3Qg==";
    linux-x64-gnu = "sha512-V7kG7ZCcySzxBL5pGMbUhJjCkKvWqWLsnLijMHaaXMxTRl233RS2uezDWQEQPfn+fBtPSXDMCDmifLVh9G0Tvg==";
  };
  tsrs = fetchurl {
    url = "https://registry.npmjs.org/@tsrs/${tsrsTarget}/-/${tsrsName}";
    hash = tsrsHashes.${tsrsTarget};
  };

  # Keep built-in versions aligned with both product.json files.
  builtinExtensions = [
    (fetchurl {
      url = "https://open-vsx.org/api/ms-vscode/js-debug/${vscodeVersion}/file/ms-vscode.js-debug-${vscodeVersion}.vsix";
      hash = "sha256-0hkuHcBHUzCzBvY34oYYmYH1SrSYZV50ak2BqjdYpKE=";
    })
    (fetchurl {
      url = "https://open-vsx.org/api/ms-vscode/js-debug-companion/1.1.3/file/ms-vscode.js-debug-companion-1.1.3.vsix";
      hash = "sha256-c4CokHh0UvFLLbeDXfqU3lOMrzWOvCY/nUbdaKxS3pM=";
    })
    (fetchurl {
      url = "https://open-vsx.org/api/ms-vscode/vscode-js-profile-table/1.0.11/file/ms-vscode.vscode-js-profile-table-1.0.11.vsix";
      hash = "sha256-qWKh5qO690yTVLf0f6lubW8EI6Y7/1XX+Xa2E0p0iuk=";
    })
    (fetchurl {
      url = "https://open-vsx.org/api/christian-kohler/path-intellisense/2.8.0/file/christian-kohler.path-intellisense-2.8.0.vsix";
      hash = "sha256-qFbkQ29Nm0sD1YHsEPgm/nnutss09eudWwE/2BeuuUA=";
    })
    (fetchurl {
      name = "tombi-1.11.4-${target}.vsix";
      url = "https://open-vsx.org/api/tombi-toml/tombi/${target}/1.11.4/file/tombi-toml.tombi-1.11.4@${target}.vsix";
      hash =
        {
          darwin-arm64 = "sha256-WSqq71dddh7VggTPUCkJF1z5GfzUvLCN4fNTYtGNDE4=";
          linux-x64 = "sha256-Og7X6sGSdK4yofZScKVaSu5ZOMxLjiyteZRTaLrNQyQ=";
        }
        .${target};
    })
  ];

  pnpmArgs = {
    src = vscode;
    version = vscodeVersion;
    pnpm = pnpm_12;
    fetcherVersion = 5;
  };
  fetchDeps = args: fetchPnpmDeps (pnpmArgs // args);

  # Skip optional agent binaries excluded from RSCode.
  trimAgents = ''
    sed -i -E '/^      .@(anthropic-ai\/claude-agent-sdk|microsoft\/copilot-sdk|openai\/codex)-(darwin|linux|win32)/d' pnpm-lock.yaml
  '';
  buildDeps = fetchDeps {
    pname = "rscode-build";
    sourceRoot = "source/build";
    hash = "sha256-n8MpbCHedAftNa7Vd08NYaDtgKv/hG1NRkc1U1AGhww=";
  };
in
stdenv.mkDerivation {
  pname = "rscode-resources";
  inherit src version;
  pnpmDeps = fetchDeps {
    pname = "rscode";
    postPatch = trimAgents;
    hash = "sha256-eLKi6mDp525fg4BIdAm2CYC3X4U5M3UkQZn9gVvWpwA=";
  };

  nativeBuildInputs = [
    nodejs_24
    node-gyp
    pnpm_12
    pnpmConfigHook
    python3
    bun
    jq
    unzip
  ]
  ++ lib.optional isLinux autoPatchelfHook;
  buildInputs = [ krb5 ] ++ lib.optional isLinux stdenv.cc.cc.lib;
  pnpmRoot = "upstream";
  postPatch = ''
    cp -R ${vscode} upstream
    chmod -R u+w upstream
    (cd upstream && ${trimAgents})
    # GNU cp lacks the macOS clone flag.
    substituteInPlace port/tools/build/build-exthost --replace-fail "'-cR'" "'-R'"
    substituteInPlace port/tools/package/app-files.ts \
      --replace-fail '(await Bun.$`git rev-parse HEAD`.cwd(root).text()).trim()' '"${src.rev}"' \
      --replace-fail 'new Date()' 'new Date(process.env.SOURCE_DATE_EPOCH * 1000)' \
      --replace-fail "notices += await crateNotices('treesitter');" ""
  '';

  buildPhase = ''
    runHook preBuild
    pnpmRoot=upstream/build
    pnpmDeps=${buildDeps}
    pnpmConfigHook
    export VSCODE_SRC="$PWD/upstream"
    (
      cd upstream
      # Link Kerberos directly to avoid dlopen of Linux sonames on macOS.
      substituteInPlace node_modules/kerberos/binding.gyp \
        --replace-fail "'kerberos_use_rtld%': 'true'" "'kerberos_use_rtld%': 'false'" \
        --replace-fail "'-lgssapi_krb5'" "'-lgssapi_krb5', '-lcom_err'" \
        --replace-fail '"-arch x86_64",' ""
      install -Dm755 ${lib.getExe ripgrep} node_modules/@vscode/ripgrep-universal/bin/${target}/rg
      pnpm run gulp compile-extensions compile-extension-media
    )
    bun port/tools/build/build-exthost
    install -Dm644 ${tsrs} native/target/tsrs/${tsrsName}
    cache=native/target/builtInExtensions-${target}
    for vsix in ${lib.escapeShellArgs builtinExtensions}; do
      unzip -q "$vsix" 'extension/*' -d "$cache"
      id=$(jq -r '.publisher + "." + .name' "$cache/extension/package.json")
      mv "$cache/extension" "$cache/$id"
    done
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    bun -e '
      import { buildProduct, copyAppFiles } from "./port/tools/package/app-files.ts";
      const product = await buildProduct();
      delete product.updateUrl;
      await Bun.write(process.env.out + "/product.json", JSON.stringify(product));
      await copyAppFiles(process.env.out, process.env.VSCODE_SRC + "/extensions", process.platform, process.arch);
    '

    # Build only shipped pnpm addons, letting binding.gyp select the platform targets.
    find "$out/node_modules/.pnpm" -name binding.gyp -printf '%h\n' | while IFS= read -r mod; do
      cd "$VSCODE_SRC/''${mod#"$out"/}"
      node-gyp rebuild
      find build/Release -maxdepth 1 -name '*.node' -exec install -Dm755 -t "$mod/build/Release" {} +
    done
    runHook postInstall
  '';
}

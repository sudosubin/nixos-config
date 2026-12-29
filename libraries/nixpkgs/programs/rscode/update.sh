#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq coreutils gnused nix nix-update common-updater-scripts
set -eu -o pipefail
shopt -s inherit_errexit

github() {
  curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "https://api.github.com/repos/$1"
}

latestVersion=$(github rokartur/rscode/releases/latest | jq -er '.tag_name | ltrimstr("v")')
currentVersion=$(nix eval --raw -f . rscode.version)

echo "latest  version: $latestVersion"
echo "current version: $currentVersion"

if [[ "$latestVersion" == "$currentVersion" ]]; then
  echo "package is up-to-date"
  exit 0
fi

rev=$(github "rokartur/rscode/commits/v$latestVersion" | jq -er '.sha')
port="https://raw.githubusercontent.com/rokartur/rscode/$rev/port"
vscode="https://raw.githubusercontent.com/microsoft/vscode/${latestVersion%.*}"

tsrs=$(curl -fsSL "$port/tools/tsrs/package.ts")
tsrsVersion=$(sed -nE "s/^const version = '([^']+)';$/\1/p" <<< "$tsrs")
typescriptCommit=$(sed -nE "s/^const typescriptCommit = '([a-f0-9]{40})';$/\1/p" <<< "$tsrs")
url="https://github.com/microsoft/TypeScript/archive/${typescriptCommit:?}.tar.gz"
typescript=$(nix store prefetch-file --json "$url" | jq --arg url "$url" '{ $url, hash }')
extensions=$(
  curl -fsSL "$vscode/product.json" "$port/product.json" \
    | jq -r '(.builtInExtensions // .portBuiltInExtensions)[] | "\(.name) \(.version)"'
)

sources() {
  local target="$1" tsrsTarget="$2" name version api release hash
  {
    curl -fsSL "https://registry.npmjs.org/@tsrs/$tsrsTarget/${tsrsVersion:?}" \
      | jq '{ tsrs: (.dist | { url: .tarball, hash: .integrity }) }'
    while read -r name version; do
      api="https://open-vsx.org/api/${name/.//}"
      # Only platform-specific extensions are published per target
      release=$(curl -fsSL "$api/$target/$version" 2> /dev/null || curl -fsSL "$api/$version")
      hash=$(curl -fsSL "$(jq -er '.files.sha256' <<< "$release")" | cut -d ' ' -f1)
      hash=$(nix hash convert --hash-algo sha256 --to sri "$hash")
      jq --arg name "$name-$version.vsix" --arg hash "$hash" '{ $name, url: .files.download, $hash }' <<< "$release"
    done <<< "$extensions" | jq -s '{ extensions: . }'
  } | jq -s add
}

darwinArm64=$(sources darwin-arm64 darwin-arm64)
linuxArm64=$(sources linux-arm64 linux-arm64-gnu)
linuxX64=$(sources linux-x64 linux-x64-gnu)
jq -n --argjson typescript "$typescript" --argjson darwinArm64 "$darwinArm64" --argjson linuxArm64 "$linuxArm64" --argjson linuxX64 "$linuxX64" \
  '{ $typescript, "aarch64-darwin": $darwinArm64, "aarch64-linux": $linuxArm64, "x86_64-linux": $linuxX64 }' > "$(dirname "$0")/sources.json"

update-source-version rscode "$latestVersion" --rev="$rev"
nix-update --version=skip rscode.native

# Both pnpm lockfiles come from the VS Code tag, shared by RSCode point releases.
if [[ "${latestVersion%.*}" != "${currentVersion%.*}" ]]; then
  update-source-version rscode --source-key=vscode --ignore-same-version --ignore-same-hash
  nix-update --version=skip --custom-dep buildDeps rscode.resources
fi

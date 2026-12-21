#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq coreutils common-updater-scripts
set -eu -o pipefail

page=$(curl -fsSL https://speed.kt.com/)
# The system options may be bundled into the main entry script.
systemOptionPath=$(
  grep -m1 -oE '/assets/systemOption-[^" ]+\.js' <<< "$page" \
    || grep -m1 -oE '/assets/index-[^" ]+\.js' <<< "$page"
)
systemOptions=$(curl -fsSL "https://speed.kt.com$systemOptionPath")
latestVersion=$(
  grep -m1 -oE 'macVersion:`[0-9][0-9.]*`' <<< "$systemOptions" \
    | cut -d '`' -f2 \
    | sed -n '1p'
)
currentVersion=$(nix eval --raw -f . kt-speed-client.version)

echo "latest  version: $latestVersion"
echo "current version: $currentVersion"

if [[ "$latestVersion" == "$currentVersion" ]]; then
  echo "package is up-to-date"
  exit 0
fi

url="https://speed.kt.com/file/ktspeed.pkg"
source=$(nix-prefetch-url "$url")
hash=$(nix-hash --to-sri --type sha256 "$source")
update-source-version kt-speed-client "$latestVersion" "$hash"

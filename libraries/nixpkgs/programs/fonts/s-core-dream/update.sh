#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl coreutils gnugrep common-updater-scripts
set -eu -o pipefail

page=$(curl -fsSL -A Mozilla/5.0 https://s-core.co.kr/company/font2/)
path=$(grep -om1 '/wp-content/[^"]*_OTF\.zip' <<< "$page")
latestVersion=$(cut -d/ -f4,5 <<< "$path" | tr -d /)
currentVersion=$(nix eval --raw -f . fonts-s-core-dream.version)

echo "latest  version: $latestVersion"
echo "current version: $currentVersion"

if [[ "$latestVersion" == "$currentVersion" ]]; then
  echo "package is up-to-date"
  exit 0
fi

update-source-version fonts-s-core-dream "$latestVersion" "" "https://s-core.co.kr$path"

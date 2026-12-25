#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl coreutils gnugrep common-updater-scripts
set -eu -o pipefail

page=$(curl -fsSL -A Mozilla/5.0 https://developer.amazon.com/en-US/alexa/branding/echo-guidelines/identity-guidelines/typography)
url=$(grep -om1 'https://[^"]*Complete_Font_Set_[^"]*\.zip' <<< "$page")
date=$(grep -oP 'Set_\K\w+(?=\.zip)' <<< "$url")
latestVersion=$(date -d "1 ${date::3} ${date:3}" +%Y%m)
currentVersion=$(nix eval --raw -f . fonts-amazon-ember.version)

echo "latest  version: $latestVersion"
echo "current version: $currentVersion"

if [[ "$latestVersion" == "$currentVersion" ]]; then
  echo "package is up-to-date"
  exit 0
fi

update-source-version fonts-amazon-ember "$latestVersion" "" "$url"

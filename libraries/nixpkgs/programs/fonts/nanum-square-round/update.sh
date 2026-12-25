#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl coreutils gnugrep common-updater-scripts
set -eu -o pipefail

page=$(curl -fsSL https://mirrors.edge.kernel.org/ubuntu/pool/universe/f/fonts-nanum/)
latestVersion=$(grep -oP 'fonts-nanum_\K\d+(?=\.orig)' <<< "$page" | sort -n | tail -n1)
currentVersion=$(nix eval --raw -f . fonts-nanum-square-round.version)

echo "latest  version: $latestVersion"
echo "current version: $currentVersion"

if [[ "$latestVersion" == "$currentVersion" ]]; then
  echo "package is up-to-date"
  exit 0
fi

update-source-version fonts-nanum-square-round "$latestVersion"

#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C

# Resume: no download or reinstall when the pinned version is installed.
if dpkg-query -W -f='${Status} ${Version}' kumir2 2>/dev/null | grep -Eq '^install ok installed 2[.]1[.]0-rc11$'; then
 echo 'Kumir 2.1.0-rc11 is already installed; skipping.'
 exit 0
fi
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
curl -fL --retry 4 --connect-timeout 20 --max-time 300 https://github.com/teanrus/astra-gia/releases/download/v2.0/kumir2.deb -o "$w/kumir2.deb"
echo "b98f5e676b3c955f62a807172f335ed53ce59a4ed04c140b4112d88983d735f7  $w/kumir2.deb" | sha256sum -c -
[[ $(dpkg-deb -f "$w/kumir2.deb" Package) == kumir2 ]]
[[ $(dpkg-deb -f "$w/kumir2.deb" Architecture) == amd64 ]]
plan=$(apt-get -s --no-remove install "$w/kumir2.deb")
printf '%s\n' "$plan"
if grep -Eq '^Remv |^Inst [^ ]+ \[' <<< "$plan"; then
 echo 'Existing package upgrade/removal detected. Stopping for review.'
 exit 1
fi
apt-get -y --no-remove install "$w/kumir2.deb"

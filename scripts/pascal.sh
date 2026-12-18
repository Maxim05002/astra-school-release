#!/usr/bin/env bash
set -Eeuo pipefail

expected='d91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72'
url='' # No anonymous download until a licensed public source is approved
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [[ -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe && -f /usr/share/applications/pascalabcnet.desktop ]]; then
 echo 'PascalABC.NET already installed; skipping.'; exit 0
fi
if [[ -n ${PASCAL_ARCHIVE:-} && -f $PASCAL_ARCHIVE ]]; then
 cp -- "$PASCAL_ARCHIVE" "$work/PascalABCNETLinux.zip"
else
 echo 'Public download is not configured; please supply PASCAL_ARCHIVE.'
 if [[ -z "$url" ]] || ! curl -fL --retry 4 --connect-timeout 20 --max-time 300 "$url" -o "$work/PascalABCNETLinux.zip"; then
   echo 'PascalABC.NET ZIP is not publicly redistributed by CatSchool.'
   echo 'For private repository, download archive via browser and rerun with PASCAL_ARCHIVE=/path/to/PascalABCNETLinux.zip.'
   exit 1
 fi
fi
echo "$expected  $work/PascalABCNETLinux.zip" | sha256sum -c -
unzip -tq "$work/PascalABCNETLinux.zip"
mkdir -p "$work/extracted"
unzip -q "$work/PascalABCNETLinux.zip" -d "$work/extracted"
exe=$(find "$work/extracted" -type f -name PascalABCNETLinux.exe -print -quit)
[[ -n "$exe" ]] || { echo 'PascalABCNETLinux.exe missing from archive'; exit 1; }
[[ "$exe" == "$work/extracted/PascalABCNETLinux/PascalABCNETLinux.exe" ]] || { echo "Unexpected archive layout"; exit 1; }
# Preserve both the application directory and sibling resources from the original archive.
install -d -m 755 /opt/pascalabcnet
cp -a -- "$work/extracted/." /opt/pascalabcnet/
chown -R root:root /opt/pascalabcnet
chmod -R a+rX /opt/pascalabcnet
cat > /usr/share/applications/pascalabcnet.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=PascalABC.NET
Comment=Pascal development environment
Exec=/usr/bin/mono /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe
Path=/opt/pascalabcnet/PascalABCNETLinux
Icon=applications-development
Terminal=false
Categories=Development;Education;
DESKTOP
echo 'PascalABC.NET installed. Test program compilation under the student account.'

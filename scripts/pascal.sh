#!/usr/bin/env bash
set -Eeuo pipefail

expected='d91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72'
if [[ -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe && -f /usr/share/applications/pascalabcnet.desktop ]]; then
 echo 'PascalABC.NET is already installed; skipping.'
 exit 0
fi
archive=$(bash "$(dirname "$0")/pascal-fetch.sh")
echo "$expected  $archive" | sha256sum -c -
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -tq "$archive"
mkdir -p "$work/extracted"
unzip -q "$archive" -d "$work/extracted"
exe="$work/extracted/PascalABCNETLinux/PascalABCNETLinux.exe"
[[ -f "$exe" ]] || { echo 'Unexpected PascalABC.NET ZIP structure'; exit 1; }

# Preserve application directory and sibling resources as shipped.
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

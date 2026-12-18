#!/usr/bin/env bash
set -Eeuo pipefail

expected='d91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72'
url='https://www.pascalabc.net/downloads/PascalABCNETLinux.zip'
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [[ -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe && -f /usr/share/applications/pascalabcnet.desktop ]]; then
 echo 'PascalABC.NET is already installed; skipping.'
 exit 0
fi

if [[ -n ${PASCAL_ARCHIVE:-} ]]; then
 [[ -f "$PASCAL_ARCHIVE" ]] || { echo "Local archive not found: $PASCAL_ARCHIVE"; exit 1; }
 echo 'Using supplied local PascalABC.NET archive.'
 cp -- "$PASCAL_ARCHIVE" "$work/PascalABCNETLinux.zip"
else
 echo "Downloading PascalABC.NET directly from developer: $url"
 curl --fail --location --retry 4 --retry-delay 3 --connect-timeout 20 --max-time 300 --proto '=https' --tlsv1.2 "$url" -o "$work/PascalABCNETLinux.zip"
fi

actual=$(sha256sum "$work/PascalABCNETLinux.zip" | cut -d' ' -f1)
if [[ "$actual" != "$expected" ]]; then
 echo 'ERROR: PascalABC.NET SHA256 does not match the previously tested version.'
 echo "Expected: $expected"
 echo "Received: $actual"
 echo 'The developer may have released a different archive. Installation stopped.'
 echo 'Use a locally verified archive with PASCAL_ARCHIVE=... or review the updated distribution before changing the pinned hash.'
 exit 1
fi

unzip -tq "$work/PascalABCNETLinux.zip"
mkdir -p "$work/extracted"
unzip -q "$work/PascalABCNETLinux.zip" -d "$work/extracted"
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

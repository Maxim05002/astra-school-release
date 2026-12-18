#!/usr/bin/env bash
set -Eeuo pipefail
u=student
if ! id "$u" >/dev/null 2>&1; then
 adduser --disabled-password --gecos "Student" "$u"
fi
h=$(getent passwd "$u" | cut -d: -f6)
[[ $h == /home/student ]] || { echo "Unexpected home directory: $h"; exit 1; }
if id -nG "$u" | tr ' ' '\n' | grep -Eq '^(sudo|adm|disk|docker|lxd|libvirt|libvirt-qemu|kvm|dialout|vboxusers|astra-admin)$'; then
 for g in sudo adm disk docker lxd libvirt libvirt-qemu kvm dialout vboxusers astra-admin; do
  if id -nG "$u" | tr ' ' '\n' | grep -Fxq "$g"; then gpasswd -d "$u" "$g"; fi
 done
fi
# School kiosk-style local account: passwordless selection on the graphical login screen.
# No PAM or SSH authentication configuration is changed. Set CATSCHOOL_PASSWORDLESS=0 to retain a password.
if [[ ${CATSCHOOL_PASSWORDLESS:-1} == 1 ]]; then
 passwd -d "$u"
 echo 'WARNING: student has an empty password; review remote-login and school security policies.'
fi

desktop=$(runuser -u "$u" -- xdg-user-dir DESKTOP 2>/dev/null || true)
[[ $desktop == "$h/"* ]] || desktop="$h/Desktop"
install -d -m 755 -o "$u" -g "$(id -gn "$u")" "$desktop"

copy_desktop() {
 local name dest
 dest=$1; shift
 for name in "$@"; do
  if [[ -f /usr/share/applications/$name ]]; then
   install -m 755 -o "$u" -g "$(id -gn "$u")" "/usr/share/applications/$name" "$desktop/$dest.desktop"
   return 0
  fi
 done
 echo "Shortcut not found: $dest"
 return 0
}
copy_desktop Python-IDLE idle.desktop idle3.desktop idle-python3.11.desktop idle3.11.desktop
copy_desktop PascalABC-NET pascalabcnet.desktop
copy_desktop CodeBlocks codeblocks.desktop
copy_desktop Kumir kumir2-classic.desktop kumir2.desktop kumir2-ide.desktop kumir2-standard.desktop
copy_desktop LibreOffice-Writer libreoffice-writer.desktop
copy_desktop LibreOffice-Calc libreoffice-calc.desktop
copy_desktop LibreOffice-Impress libreoffice-impress.desktop
copy_desktop Browser chromium.desktop chromium-browser.desktop
echo "Student account: $(id "$u")"
echo "Desktop: $desktop"
echo 'GUI login and desktop icons require manual verification.'

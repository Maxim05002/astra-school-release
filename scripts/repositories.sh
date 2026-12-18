#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C
[[ $EUID -eq 0 ]] || { echo 'Run with sudo'; exit 1; }
[[ -r /etc/astra_version ]] && grep -Eq '^1\.8([.]|$)' /etc/astra_version || { echo 'Requires Astra Linux 1.8'; exit 1; }
[[ $(dpkg --print-architecture) == amd64 ]] || { echo 'Requires amd64'; exit 1; }
src=/etc/apt/sources.list
[[ -f $src ]] || { echo 'Missing sources.list'; exit 1; }
backup=$(mktemp /etc/apt/sources.list.catschool.XXXXXXXX)
cp -p "$src" "$backup"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
awk '
  /^[[:space:]]*deb[[:space:]]+cdrom:/ {print "# " $0; next}
  /^[[:space:]]*#[[:space:]]*deb[[:space:]]+(\[[^]]+\][[:space:]]+)?https:\/\/download\.astralinux\.ru\/astra\/stable\/1\.8_x86-64\/repository-(main|extended)\// {
    sub(/^[[:space:]]*#[[:space:]]*/, "")
  }
  {print}
' "$src" > "$tmp"
for repo in main extended; do
  if ! grep -Eq "^[[:space:]]*deb[[:space:]]+(\[[^]]+\][[:space:]]+)?https://download[.]astralinux[.]ru/astra/stable/1[.]8_x86-64/repository-${repo}/" "$tmp"; then
    echo "Missing official repository-${repo} entry; sources.list unchanged."
    exit 1
  fi
done
if ! cmp -s "$src" "$tmp"; then
  echo "APT sources backup: $backup"
  diff -u "$src" "$tmp" || true
  rollback() { cp -p "$backup" "$src"; echo 'APT sources restored after failure.'; }
  trap 'rollback; exit 1' ERR
  cat "$tmp" > "$src"
fi
apt-get -o APT::Update::Error-Mode=any update
trap - ERR
echo 'Official Astra repositories checked.'

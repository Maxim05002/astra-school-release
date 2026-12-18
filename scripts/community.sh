#!/bin/bash
set -Eeuo pipefail
s=/etc/apt/sources.list.d/catschool-community.list
p=/etc/apt/preferences.d/00-catschool-community.pref
k=/etc/apt/keyrings/catschool-community.gpg
for f in "$s" "$p" "$k"; do [[ ! -e $f ]] || exit 1; done
if grep -Rqs 'dl.astralinux.community' /etc/apt/sources.list /etc/apt/sources.list.d; then exit 1; fi
w=$(mktemp -d)
trap 'rm -f "$s" "$p" "$k"; rm -rf "$w"' EXIT
curl -fsSL --retry 3 https://dl.astralinux.community/alse_cmnt_repo_gpg.key -o "$w/key"
fpr=$(gpg --batch --show-keys --with-colons "$w/key" | awk -F: '$1=="fpr" && !seen++ {print $10}')
[[ $fpr == 033210F6A6C24AA24EE72D5BADD05FA35ED3C3E5 ]]
install -d /etc/apt/keyrings
gpg --batch --dearmor -o "$k" "$w/key"
chmod 644 "$k"
echo "deb [signed-by=$k] https://dl.astralinux.community/alse/1.8 1.8_x86-64 main contrib non-free" > "$s"
cat > "$p" <<'PIN'
Package: codeblocks codeblocks-common libcodeblocks0 libastyle3 libwxsmithlib0
Pin: origin dl.astralinux.community
Pin-Priority: 100

Package: *
Pin: origin dl.astralinux.community
Pin-Priority: -1
PIN
apt-get -o APT::Update::Error-Mode=any update
plan=$(apt-get -s --no-remove --no-install-recommends install codeblocks)
echo "$plan"
if grep -Eq '^Inst [^ ]+ \[' <<< "$plan"; then exit 1; fi
apt-get -y --no-remove --no-install-recommends install codeblocks

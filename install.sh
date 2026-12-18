#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C
[[ $EUID -eq 0 ]] || { echo 'Run: sudo bash install.sh'; exit 1; }
[[ -r /etc/astra_version ]] && grep -Eq '^1[.]8([.]|$)' /etc/astra_version || { echo 'Requires Astra Linux 1.8'; exit 1; }
[[ $(dpkg --print-architecture) == amd64 ]] || { echo 'Requires amd64'; exit 1; }
cd "$(dirname "$(realpath "$0")")"
exec > >(tee -a /var/log/catschool-install.log) 2>&1
CURRENT_STAGE=preflight
STATUS=/var/log/catschool-status.txt
report() {
 local msg="$1"
 printf '%s | %s\n' "$(date -Is)" "$msg" | tee -a "$STATUS"
}
failed() {
 local rc=$? line=$1
 report "FAILED: $CURRENT_STAGE (line $line, exit $rc)"
 echo "Details: /var/log/catschool-install.log"
 exit "$rc"
}
trap 'failed "$LINENO"' ERR
run_stage() {
 CURRENT_STAGE="$1"
 shift
 report "START: $CURRENT_STAGE"
 "$@"
 report "PASS: $CURRENT_STAGE"
}
echo 'CatSchool Linux v0.2-beta | PILOT ONLY (official Pascal download)'
read -r -p 'Proceed on a TEST computer? [y/N] ' consent
[[ $consent == y || $consent == Y ]] || exit 0

# Download and verify Pascal BEFORE altering any APT sources or packages.
if [[ ! -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe ]]; then
 CURRENT_STAGE=pascal-preflight
 expected='d91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72'
 if [[ -z ${PASCAL_ARCHIVE:-} ]]; then
  command -v curl >/dev/null || { echo 'curl is required for the initial download'; exit 1; }
  STAGING=$(mktemp -d)
  trap 'rm -rf "$STAGING"' EXIT
  PASCAL_ARCHIVE="$STAGING/PascalABCNETLinux.zip"
  echo 'Downloading PascalABC.NET from the official developer website...'
  curl --fail --location --retry 4 --retry-delay 3 --connect-timeout 20 --max-time 300 --proto '=https' --tlsv1.2 'https://www.pascalabc.net/downloads/PascalABCNETLinux.zip' -o "$PASCAL_ARCHIVE"
 else
  [[ -f "$PASCAL_ARCHIVE" ]] || { echo "Archive not found: $PASCAL_ARCHIVE"; exit 1; }
 fi
 echo "$expected  $PASCAL_ARCHIVE" | sha256sum -c - || {
  echo 'PascalABC.NET checksum changed. Installation stopped before OS modifications.'
  echo 'Use a known verified archive with PASCAL_ARCHIVE=/absolute/path.'
  exit 1
 }
 export PASCAL_ARCHIVE
 report 'PASS: Pascal archive integrity'
fi
report "SESSION: $(hostname); Astra $(cat /etc/astra_version)"
run_stage repositories bash scripts/repositories.sh
packages=(python3 idle gcc g++ fpc mono-devel libgdiplus curl unzip gnupg)
CURRENT_STAGE=base-packages
plan=$(apt-get -s --no-remove --no-install-recommends install "${packages[@]}")
printf '%s\n' "$plan"
if grep -Eq '^Inst (mono-xsp[^ ]*|mono-complete)( |:)' <<< "$plan"; then
 echo 'Refusing to install Mono XSP web server'; exit 1
fi
run_stage base-packages apt-get -y --no-remove --no-install-recommends install "${packages[@]}"
if command -v codeblocks >/dev/null 2>&1; then
 report 'SKIP: Code::Blocks installed'
else
 run_stage codeblocks bash scripts/community.sh
fi
command -v codeblocks
run_stage kumir bash scripts/kumir.sh
run_stage pascal bash scripts/pascal.sh
run_stage student bash scripts/student.sh
run_stage verify bash scripts/verify.sh
run_stage security bash scripts/security.sh
report 'SUCCESS: all automatic checks passed'
echo 'GUI test as student and school IT security approval are still required.'
echo 'Status: /var/log/catschool-status.txt'

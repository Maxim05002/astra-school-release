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
echo 'CatSchool Linux v0.2-beta | PILOT ONLY'
# Local fallback is essential while the GitHub repository is private.
if [[ ! -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe ]]; then
 if [[ -z ${PASCAL_ARCHIVE:-} || ! -f ${PASCAL_ARCHIVE:-} ]]; then
  echo 'A verified PascalABC.NET ZIP is required. Public redistribution is not enabled.'
  echo 'Obtain the archive from a legitimate source, then run:'
  echo 'sudo env PASCAL_ARCHIVE=/absolute/path/PascalABCNETLinux.zip bash install.sh'
  exit 1
 fi
 echo 'd91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72  '"$PASCAL_ARCHIVE" | sha256sum -c -
fi
read -r -p 'Proceed on a TEST computer? [y/N] ' consent
[[ $consent == y || $consent == Y ]] || exit 0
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

#!/usr/bin/env bash
set -Eeuo pipefail
# Print only a verified ZIP path to stdout; diagnostics go to stderr.
expected='d91c31a6d3c8777218528886b810d2a316372a2d41238c38c7918cc0c5187e72'
project_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
cache_dir=/var/cache/catschool
cache_file="$cache_dir/PascalABCNETLinux.zip"
check_file() {
 local candidate=$1 actual
 [[ -f $candidate ]] || return 1
 actual=$(sha256sum -- "$candidate" | cut -d' ' -f1)
 if [[ $actual == "$expected" ]]; then realpath -- "$candidate"; return 0; fi
 echo "Ignoring ZIP with unexpected SHA256: $candidate ($actual)" >&2
 return 1
}
if [[ -n ${PASCAL_ARCHIVE:-} ]]; then
 check_file "$PASCAL_ARCHIVE" || { echo "Invalid local archive: $PASCAL_ARCHIVE" >&2; exit 1; }
 exit 0
fi
if check_file "$cache_file"; then exit 0; fi
home_dir=''
if [[ -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then
 home_dir=$(getent passwd "$SUDO_USER" | cut -d: -f6)
fi
candidates=(
 "$project_dir/PascalABCNETLinux.zip"
 "$project_dir/packages/PascalABCNETLinux.zip"
 "$(dirname "$project_dir")/PascalABCNETLinux.zip"
)
if [[ -n $home_dir ]]; then
 candidates+=(
   "$home_dir/Документы/PascalABCNETLinux.zip"
   "$home_dir/Загрузки/PascalABCNETLinux.zip"
   "$home_dir/Documents/PascalABCNETLinux.zip"
   "$home_dir/Downloads/PascalABCNETLinux.zip"
 )
fi
for candidate in "${candidates[@]}"; do
 if found=$(check_file "$candidate"); then
   echo "Using verified local ZIP: $candidate" >&2
   mkdir -p "$cache_dir"
   install -m 644 -- "$found" "$cache_file"
   check_file "$cache_file"
   exit 0
 fi
done
command -v curl >/dev/null || { echo 'curl missing; supply the verified ZIP locally.' >&2; exit 1; }
mkdir -p "$cache_dir"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
urls=(
 'https://www.pascalabc.net/downloads/PascalABCNETLinux.zip'
 'https://pascalabc.net/downloads/PascalABCNETLinux.zip'
)
for url in "${urls[@]}"; do
 echo "Trying official source: $url" >&2
 if curl --fail --location --silent --show-error --retry 1 --retry-delay 2 \
   --connect-timeout 10 --max-time 100 --proto '=https' --proto-redir '=https' \
   --tlsv1.2 "$url" -o "$work/PascalABCNETLinux.zip"; then
   if found=$(check_file "$work/PascalABCNETLinux.zip"); then
     install -m 644 -- "$found" "$cache_file"
     check_file "$cache_file"
     exit 0
   fi
 fi
done
cat >&2 <<'MESSAGE'
Could not download the tested PascalABC.NET ZIP from official sources.
No OS package or repository changes were made by the download step.
Place the verified PascalABCNETLinux.zip next to install.sh or in your
Documents/Downloads folder, or set PASCAL_ARCHIVE to its absolute path.
SHA256 verification must not be disabled.
MESSAGE
exit 1

#!/usr/bin/env bash
set -Eeuo pipefail
for bin in python3 gcc g++ fpc mono mcs codeblocks; do command -v "$bin"; done
python3 -c 'import idlelib, tkinter; print("Python IDLE OK")'
dpkg-query -W -f='Kumir: ${Status} ${Version}\n' kumir2
test -f /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe
test -f /usr/share/applications/pascalabcnet.desktop
grep -Fq 'Exec=/usr/bin/mono /opt/pascalabcnet/PascalABCNETLinux/PascalABCNETLinux.exe' /usr/share/applications/pascalabcnet.desktop
echo 'PascalABC.NET executable and launcher OK'
id student
if dpkg-query -W -f='${Status}' mono-xsp4 2>/dev/null | grep -q '^install ok installed$'; then
 echo 'ERROR: Mono XSP4 installed'; exit 1
fi
if ss -ltn | awk 'NR > 1 {print $4}' | grep -Eq '(^|[.:])8084$'; then echo 'ERROR: port 8084 listening'; exit 1; fi
echo 'Checks passed. Manually check desktop GUI and student account.'

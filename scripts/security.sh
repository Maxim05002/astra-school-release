#!/usr/bin/env bash
set -Eeuo pipefail
echo 'CatSchool security audit'
if systemctl is-active --quiet mono-xsp4.service; then echo 'FAIL: Mono XSP4 active'; exit 1; fi
if ss -H -ltn 'sport = :8084' | grep -q .; then echo 'FAIL: TCP port 8084 listening'; exit 1; fi
if id -nG student | tr ' ' '\n' | grep -Eq '^(sudo|adm|disk|docker|lxd|libvirt|libvirt-qemu|kvm|dialout|astra-admin)$'; then
 echo 'FAIL: student has elevated group membership'; exit 1
fi
if [[ -f /etc/apt/sources.list.d/catschool-community.list ]]; then
 echo 'FAIL: temporary community repo is still configured'; exit 1
fi
echo 'Security audit passed; network policy should still be reviewed by school IT.'

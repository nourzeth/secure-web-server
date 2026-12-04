#!/bin/bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Run as root: sudo ./scripts/ssh-harden.sh"
  exit 1
fi

cat > /etc/ssh/sshd_config.d/00-hardening.conf <<'EOF'
PasswordAuthentication no
PermitRootLogin no
EOF

sshd -t
systemctl restart ssh
sshd -T | grep -E "passwordauthentication|permitrootlogin"

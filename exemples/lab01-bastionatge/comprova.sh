#!/usr/bin/env bash
# Laboratori 1 · Comprova les mesures de bastionatge i repeteix l'auditoria de Lynis. S'executa dins.
set -uo pipefail
# shellcheck disable=SC1091
. /etc/os-release
FALL=0
ok()   { printf '[OK]    %s\n' "$1"; }
mal()  { printf '[ERROR] %s\n' "$1"; FALL=$((FALL + 1)); }

# L'autèntica configuració efectiva d'SSH (no el que posa al fitxer).
install -d -m 0755 /run/sshd 2>/dev/null || true
efectiu=$(sshd -T 2>/dev/null)
if echo "$efectiu" | grep -qi '^passwordauthentication no'; then ok "SSH sense contrasenya"; else mal "SSH encara accepta contrasenya"; fi
if echo "$efectiu" | grep -qi '^permitrootlogin no';        then ok "Root no pot entrar per SSH"; else mal "Root pot entrar per SSH"; fi
if systemctl is-active --quiet fail2ban;                    then ok "fail2ban actiu"; else mal "fail2ban no actiu"; fi

# Lynis, si hi és (l'índex abans/després es compara a mà).
if command -v lynis > /dev/null; then
  lynis audit system --quick --no-colors > /root/lynis-despres.txt 2>&1 || true
  grep -i "hardening index" /root/lynis-despres.txt | tail -1
fi

if [ "$FALL" -gt 0 ]; then echo "$FALL comprovacions han fallat."; exit 1; fi
echo "Totes les comprovacions correctes."

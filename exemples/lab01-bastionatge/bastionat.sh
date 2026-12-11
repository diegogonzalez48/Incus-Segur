#!/usr/bin/env bash
# Laboratori 1 · Bastionatge d'un contenidor (Ubuntu 26.04 o AlmaLinux 10). S'executa DINS del contenidor.
# Idempotent: es pot tornar a executar. Aplica només el que té sentit dins d'un contenidor Incus.
set -euo pipefail
# shellcheck disable=SC1091
. /etc/os-release

cal() { command -v "$1" > /dev/null; }

if [ "$ID" = "ubuntu" ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q
  apt-get -y -q install openssh-server fail2ban auditd
elif [ "$ID" = "almalinux" ] || [ "$ID" = "rocky" ]; then
  dnf -y -q install openssh-server fail2ban audit
else
  echo "Sistema no previst: $ID"; exit 1
fi

# 1. SSH només amb clau. El primer valor que es llegeix a sshd_config és el que val, i els fitxers de
#    sshd_config.d/ es llegeixen per ordre alfabètic: per això el nostre es diu 01-.
install -d -m 0755 /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/01-bastionat.conf <<'SSHD'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
X11Forwarding no
MaxAuthTries 3
SSHD
install -d -m 0755 /run/sshd    # sshd -t i sshd necessiten aquest directori
sshd -t                         # valida la sintaxi abans de reiniciar (si no, perdríem l'accés)
systemctl enable ssh 2> /dev/null || systemctl enable sshd 2> /dev/null || true
systemctl restart ssh 2> /dev/null || systemctl restart sshd

# 2. fail2ban contra la força bruta a SSH.
cat > /etc/fail2ban/jail.d/sshd.local <<'F2B'
[sshd]
enabled = true
maxretry = 3
bantime = 1h
F2B
systemctl enable --now fail2ban

# 3. Auditoria: vigilar els fitxers d'identitat.
install -d -m 0755 /etc/audit/rules.d
cat > /etc/audit/rules.d/identitat.rules <<'AUD'
-w /etc/passwd -p wa -k identitat
-w /etc/shadow -p wa -k identitat
-w /etc/group  -p wa -k identitat
-w /usr/bin/sudo -p x -k ordres_sudo
AUD
# Dins d'un contenidor, l'auditd de l'amfitrió és qui mana sobre el subsistema d'auditoria del nucli:
# per això aquí pot no arrencar. És un bon punt per explicar què és responsabilitat de l'amfitrió.
systemctl enable auditd 2> /dev/null || true
if ! systemctl restart auditd 2> /dev/null; then
  echo "AVÍS: auditd no arrenca dins del contenidor (l'auditoria del nucli és de l'amfitrió). Vegeu la pàgina del laboratori."
fi

# 4. El que NO té sentit dins d'un contenidor i per tant NO fem (ho fa l'amfitrió):
#    tallafocs del nucli per a tota la màquina, mòduls del nucli, sysctl de xarxa globals, xifratge de disc.
echo "Bastionatge aplicat. Comprovació: ./comprova.sh"

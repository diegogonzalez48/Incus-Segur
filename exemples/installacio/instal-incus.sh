#!/usr/bin/env bash
# Instal·la i inicialitza Incus a Ubuntu 26.04 o AlmaLinux 10. És idempotent: es pot tornar a executar.
#
#   sudo ORIGEN=zabbly PRESEED=preseed.yaml USUARI="$USER" ./instal-incus.sh
#
# Variables:
#   ORIGEN   Ubuntu: zabbly (Incus 7.0 LTS, per defecte) o distro (paquet d'Ubuntu, branca 6.0 LTS).
#            AlmaLinux: s'ignora (només hi ha el COPR neelc/incus, que no és oficial).
#   PRESEED  Fitxer YAML per a `incus admin init --preseed`. Si no n'hi ha, es fa `--minimal`.
#   USUARI   Usuari que s'afegeix al grup incus-admin (equival a donar-li root!). Buit = cap.
set -euo pipefail

ORIGEN="${ORIGEN:-zabbly}"
PRESEED="${PRESEED:-}"
USUARI="${USUARI:-}"
# Empremta publicada a https://github.com/zabbly/incus (comprova-la si canvia).
ZABBLY_FPR="4EFC590696CB15B87C73A3AD82CC8797C838DCFD"
COPR_REPO="https://copr.fedorainfracloud.org/coprs/neelc/incus/repo/rhel+epel-10/neelc-incus-rhel+epel-10.repo"

# --- Validació abans de tocar res --------------------------------------------------------------------
[ "$(id -u)" -eq 0 ] || { echo "Cal executar-lo com a root (sudo)."; exit 1; }
case "$ORIGEN" in zabbly|distro) ;; *) echo "ORIGEN ha de ser zabbly o distro"; exit 1 ;; esac
if [ -n "$PRESEED" ] && [ ! -s "$PRESEED" ]; then echo "No trobo el fitxer PRESEED=$PRESEED"; exit 1; fi
if [ -n "$USUARI" ] && ! id "$USUARI" > /dev/null 2>&1; then echo "No existeix l'usuari $USUARI"; exit 1; fi
# shellcheck disable=SC1091
. /etc/os-release

instal_ubuntu() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q
  apt-get -y -q install curl gpg ca-certificates btrfs-progs python3-yaml
  if [ "$ORIGEN" = "zabbly" ]; then
    local clau
    clau=$(mktemp)
    curl -fsSL https://pkgs.zabbly.com/key.asc -o "$clau"
    # La clau només s'accepta si l'empremta coincideix amb la publicada.
    if ! gpg --show-keys --with-colons "$clau" | awk -F: '$1 == "fpr" {print $10}' | grep -qx "$ZABBLY_FPR"; then
      echo "L'empremta de la clau de Zabbly no coincideix. Aturo la instal·lació."; rm -f "$clau"; exit 1
    fi
    install -D -m 0644 "$clau" /etc/apt/keyrings/zabbly.asc
    rm -f "$clau"
    cat > /etc/apt/sources.list.d/zabbly-incus-lts-7.0.sources <<EOF
Enabled: yes
Types: deb
URIs: https://pkgs.zabbly.com/incus/lts-7.0
Suites: ${VERSION_CODENAME}
Components: main
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/zabbly.asc
EOF
    apt-get update -q
  fi
  apt-cache policy incus | sed -n '1,4p'   # mostra d'on sortirà el paquet
  apt-get -y -q install incus
}

instal_almalinux() {
  dnf -y -q install epel-release curl python3-pyyaml
  [ -f /etc/yum.repos.d/neelc-incus-rhel+epel-10.repo ] || \
    curl -fsSL "$COPR_REPO" -o /etc/yum.repos.d/neelc-incus-rhel+epel-10.repo
  dnf -y install incus incus-tools
  # Rangs d'UID/GID per als contenidors sense privilegis (el paquet no els crea).
  grep -q '^root:' /etc/subuid || echo "root:1000000:1000000000" >> /etc/subuid
  grep -q '^root:' /etc/subgid || echo "root:1000000:1000000000" >> /etc/subgid
  systemctl enable --now incus.service
}

case "$ID" in
  ubuntu)                  instal_ubuntu ;;
  almalinux|rocky|rhel)    instal_almalinux ;;
  *) echo "Sistema no previst: $ID"; exit 1 ;;
esac

# --- Inicialització (només si encara no està inicialitzat) -------------------------------------------
if [ -z "$(incus storage list --format csv)" ]; then
  if [ -n "$PRESEED" ]; then
    fitxer=$(mktemp)
    cp "$PRESEED" "$fitxer"
    # Si el nucli no té btrfs (p. ex. alguns nuclis d'EL10), es fa servir el controlador dir.
    if grep -q 'driver: btrfs' "$fitxer" && ! modprobe -n btrfs 2> /dev/null && ! grep -qw btrfs /proc/filesystems; then
      echo "Sense btrfs al nucli: faig servir el controlador dir."
      sed -i 's/driver: btrfs/driver: dir/; s/^      size: [0-9]*GiB$/      {}/' "$fitxer"
    fi
    incus admin init --preseed < "$fitxer"
    rm -f "$fitxer"
  else
    incus admin init --minimal
  fi
else
  echo "Incus ja està inicialitzat: no toco la configuració."
fi

# firewalld (AlmaLinux) bloqueja el DHCP i el DNS del pont si no és a la zona de confiança.
if systemctl is-active --quiet firewalld; then
  firewall-cmd -q --permanent --zone=trusted --add-interface=incusbr0
  firewall-cmd -q --reload
fi

if [ -n "$USUARI" ]; then
  usermod -aG incus-admin "$USUARI"
  echo "AVÍS: $USUARI és a incus-admin. Això equival a donar-li accés de root a aquesta màquina."
fi

incus version
incus storage list
incus network list --format compact

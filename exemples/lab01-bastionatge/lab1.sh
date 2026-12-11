#!/usr/bin/env bash
# Laboratori 1 · Bastionatge amb Ansible d'un contenidor Ubuntu i (si hi ha imatge) un AlmaLinux.
# S'executa a la VM amfitriona (incus01), on hi ha Incus i Ansible.
#   ./lab1.sh up        → crea els contenidors i fa la línia de base de Lynis
#   ./lab1.sh bastiona  → aplica bastionat.yml amb Ansible (connector incus)
#   ./lab1.sh comprova  → torna a passar Lynis i comprova SSH/fail2ban a cada contenidor
#   ./lab1.sh down
set -euo pipefail
cd "$(dirname "$0")"
IMATGE_UBU="${IMATGE_UBU:-images:ubuntu/26.04/cloud}"
# L'AlmaLinux només s'inclou si existeix la imatge (al laboratori real: images:almalinux/10/cloud).
IMATGE_ALMA="${IMATGE_ALMA:-images:almalinux/10/cloud}"

existeix() { incus info "$1" > /dev/null 2>&1; }
te_imatge() { incus image info "$1" > /dev/null 2>&1 || incus image info "${1%%:*}:${1#*:}" > /dev/null 2>&1; }

lynis_de() {
  incus exec "$1" -- sh -c 'command -v lynis >/dev/null || { (command -v apt-get >/dev/null && (apt-get update -q && apt-get -y -q install lynis)) || dnf -y -q install lynis; }; lynis audit system --quick --no-colors 2>/dev/null | grep -i "hardening index" | tail -1' < /dev/null
}

up() {
  python3 -c 'import sys, yaml; [yaml.safe_load(open(f)) for f in sys.argv[1:]]' inventari.yml bastionat.yml
  existeix lab1-ubu01 || incus launch "$IMATGE_UBU" lab1-ubu01 < /dev/null
  if te_imatge "$IMATGE_ALMA"; then
    existeix lab1-alma01 || incus launch "$IMATGE_ALMA" lab1-alma01 < /dev/null
  else
    echo "No hi ha la imatge $IMATGE_ALMA: el laboratori continua només amb Ubuntu."
  fi
  for n in lab1-ubu01 lab1-alma01; do
    existeix "$n" || continue
    incus exec "$n" -- cloud-init status --wait < /dev/null > /dev/null 2>&1 || true
    echo "Índex de Lynis ABANS a $n: $(lynis_de "$n")"
  done
}

bastiona() {
  # Si falta l'AlmaLinux, el treiem de l'inventari sobre la marxa (no és un error).
  local extra=()
  existeix lab1-alma01 || extra=(--limit '!alma01')
  ansible-playbook -i inventari.yml bastionat.yml "${extra[@]}"
}

comprova() {
  for n in lab1-ubu01 lab1-alma01; do
    existeix "$n" || continue
    echo "══ $n"
    incus file push comprova.sh "$n/root/comprova.sh" --mode 0755 -q
    incus exec "$n" -- /root/comprova.sh < /dev/null || true
  done
}

down() {
  for n in lab1-ubu01 lab1-alma01; do if existeix "$n"; then incus delete --force "$n"; fi; done
}

case "${1:-}" in
  up) up ;; bastiona) bastiona ;; comprova) comprova ;; down) down ;;
  *) echo "Ús: $0 up|bastiona|comprova|down"; exit 1 ;;
esac

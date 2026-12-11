#!/usr/bin/env bash
# Laboratori 2 · Topologia WAN/LAN/DMZ de 0378 amb contenidors Incus.
#
#             lab2-wan 10.0.0.0/24                      lab2-dmz 172.16.0.0/24
#   atacant (.66) ─────────── (.2) fw01 (.1) ─────────── web01 (.10)  Nginx
#                                    │ (.1)
#                             lab2-lan 192.168.10.0/24
#                                    │
#                                pc01 (.20)
#
# Els tres segments són ponts SENSE adreça a l'amfitrió (ipv4.address=none): l'amfitrió no hi és i
# no hi encamina res. Cada node té també eth0 a lab2-gestio (NAT) per instal·lar paquets, amb
# port_isolation (els nodes no es veuen entre ells) i una ACL que impedeix sortir cap a xarxes privades.
#
#   ./lab2.sh up        → crea xarxes, ACL, perfils i nodes, i els configura (idempotent)
#   ./lab2.sh prova     → comprova la política del tallafocs i l'aïllament
#   ./lab2.sh estat     → nodes, adreces i memòria
#   ./lab2.sh down      → ho esborra tot (nodes, perfils, ACL i xarxes del laboratori)
set -euo pipefail
cd "$(dirname "$0")"

IMATGE="${IMATGE:-images:ubuntu/26.04/cloud}"
IMATGE_ATACANT="${IMATGE_ATACANT:-images:kali/current/cloud}"

# node | perfil del segment | guió de configuració
NODES=(
  "fw01|lab2-fw|fw01.sh"
  "web01|lab2-dmz|web01.sh"
  "pc01|lab2-lan|eines.sh"
  "atacant|lab2-wan|eines.sh"
)
XARXES_L2=(lab2-wan lab2-lan lab2-dmz)

existeix_xarxa()  { incus network show "$1" > /dev/null 2>&1; }
existeix_node()   { incus info "$1" > /dev/null 2>&1; }

valida() {
  command -v incus > /dev/null || { echo "No trobo l'ordre incus."; exit 1; }
  for f in perfils/*.yaml nodes/*.yaml; do
    python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$f" || { echo "YAML incorrecte: $f"; exit 1; }
  done
  for f in provision/*.sh; do bash -n "$f" || { echo "Sintaxi incorrecta: $f"; exit 1; }; done
}

up() {
  valida
  local inici=$SECONDS
  # 1. Xarxes
  existeix_xarxa lab2-gestio || incus network create lab2-gestio \
    ipv4.address=10.201.0.1/24 ipv4.nat=true ipv6.address=none
  for x in "${XARXES_L2[@]}"; do
    existeix_xarxa "$x" || incus network create "$x" ipv4.address=none ipv6.address=none
  done

  # 2. ACL de la xarxa de gestió: sortida a Internet sí; cap a xarxes privades (l'amfitrió, l'aula) no.
  incus network acl show lab2-gestio > /dev/null 2>&1 || incus network acl create lab2-gestio
  incus network acl edit lab2-gestio <<'EOF'
description: Lab 2 · només Internet per instal·lar paquets
egress:
  - action: reject
    state: enabled
    destination: 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16
    description: Ni l'amfitrió ni l'aula ni el laboratori per la xarxa de gestió
  - action: allow
    state: enabled
    description: La resta (Internet a través del NAT)
ingress: []
EOF
  incus network set lab2-gestio security.acls=lab2-gestio

  # 3. Perfils
  ../perfils/aplica-perfils.sh perfils

  # 4. Nodes
  local entrada node perfil imatge
  for entrada in "${NODES[@]}"; do
    IFS='|' read -r node perfil _ <<< "$entrada"
    if existeix_node "$node"; then echo "$node ja existeix."; continue; fi
    imatge="$IMATGE"; [ "$node" = "atacant" ] && imatge="$IMATGE_ATACANT"
    incus launch "$imatge" "$node" --profile lab2-base --profile "$perfil" \
      --config cloud-init.network-config="$(cat "nodes/$node.yaml")" < /dev/null
  done

  # 5. Configuració de cada node (els guions són idempotents).
  local guio
  for entrada in "${NODES[@]}"; do
    IFS='|' read -r node _ guio <<< "$entrada"
    echo "── $node: $guio"
    incus exec "$node" -- cloud-init status --wait < /dev/null > /dev/null || true
    incus file push "provision/$guio" "$node/root/$guio" --mode 0755
    incus exec "$node" -- "/root/$guio" < /dev/null
  done
  echo "Laboratori a punt en $((SECONDS - inici)) s."
  estat
}

estat() {
  incus list '^(fw01|web01|pc01|atacant)$' --columns ns4 --format compact
  local entrada node
  for entrada in "${NODES[@]}"; do
    IFS='|' read -r node _ _ <<< "$entrada"
    existeix_node "$node" || continue
    printf '%-8s memòria en ús: %s\n' "$node" \
      "$(incus info "$node" | awk '/Memory \(current\)|Memòria \(actual\)/ {print $NF; exit}')"
  done
}

# Una prova: descripció, node d'origen, resultat esperat (obert/tancat) i ordre.
FALLADES=0
comprova() {
  local desc=$1 node=$2 esperat=$3; shift 3
  local resultat=tancat
  if incus exec "$node" -- "$@" < /dev/null > /dev/null 2>&1; then resultat=obert; fi
  if [ "$resultat" = "$esperat" ]; then
    printf '[OK]    %s (%s)\n' "$desc" "$resultat"
  else
    printf '[ERROR] %s (esperat %s, obtingut %s)\n' "$desc" "$esperat" "$resultat"
    FALLADES=$((FALLADES + 1))
  fi
}

prova() {
  local gestio_pc01
  gestio_pc01=$(incus list pc01 --columns 4 --format csv | grep -o '10\.201\.0\.[0-9]*' | head -1)
  comprova "LAN → DMZ HTTP"                 pc01    obert  curl -s -m 3 -o /dev/null http://172.16.0.10
  comprova "LAN → DMZ SSH"                  pc01    obert  nc -z -w 3 172.16.0.10 22
  comprova "WAN → DMZ HTTP"                 atacant obert  curl -s -m 3 -o /dev/null http://172.16.0.10
  comprova "WAN → DMZ SSH"                  atacant tancat nc -z -w 3 172.16.0.10 22
  comprova "WAN → LAN SSH"                  atacant tancat nc -z -w 3 192.168.10.20 22
  comprova "WAN → fw01 SSH"                 atacant tancat nc -z -w 3 10.0.0.2 22
  comprova "DMZ → LAN (web01 compromès)"    web01   tancat nc -z -w 3 192.168.10.20 22
  comprova "Gestió: atacant → pc01 (port_isolation)" atacant tancat ping -c 2 -W 2 "${gestio_pc01:-10.201.0.250}"
  comprova "Gestió: atacant → amfitrió SSH (ACL)"    atacant tancat nc -z -w 3 10.201.0.1 22
  echo "Registre del tallafocs (darrers descartats):"
  incus exec fw01 -- sh -c < /dev/null "journalctl -k -n 5 --no-pager 2>/dev/null | grep 'fw01 ' || echo '  (el nucli no exposa el registre dins del contenidor; vegeu la pàgina del laboratori)'"
  if [ "$FALLADES" -gt 0 ]; then echo "$FALLADES comprovacions han fallat."; exit 1; fi
  echo "Totes les comprovacions correctes."
}

down() {
  local entrada node x
  for entrada in "${NODES[@]}"; do
    IFS='|' read -r node _ _ <<< "$entrada"
    if existeix_node "$node"; then incus delete --force "$node"; fi
  done
  for f in perfils/*.yaml; do
    x=$(basename "$f" .yaml)
    if incus profile show "$x" > /dev/null 2>&1; then incus profile delete "$x"; fi
  done
  if existeix_xarxa lab2-gestio; then incus network unset lab2-gestio security.acls; fi
  if incus network acl show lab2-gestio > /dev/null 2>&1; then incus network acl delete lab2-gestio; fi
  for x in "${XARXES_L2[@]}" lab2-gestio; do
    if existeix_xarxa "$x"; then incus network delete "$x"; fi
  done
  echo "Laboratori 2 esborrat."
}

case "${1:-}" in
  up)    up ;;
  prova) prova ;;
  estat) estat ;;
  down)  down ;;
  *) echo "Ús: $0 up|prova|estat|down"; exit 1 ;;
esac

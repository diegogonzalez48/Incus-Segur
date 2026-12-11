#!/usr/bin/env bash
# Munta un servidor d'imatges propi del centre amb el format simplestreams (fitxers estàtics sobre HTTPS).
# El client s'hi connecta amb:  incus remote add centre https://imatges.empresa.lab --protocol=simplestreams
#   ./servidor-simplestreams.sh add <arrel> <imatge-o-fitxers>   → afegeix una imatge a l'arbre
#   ./servidor-simplestreams.sh list <arrel>
# Després, publica <arrel> amb un servidor web amb HTTPS i un certificat vàlid (Nginx, la CA del curs).
set -euo pipefail
ARREL="${2:?Ús: $0 <add|list> <arrel> [imatge]}"
export INCUS_SIMPLESTREAMS="$ARREL"   # incus-simplestreams treballa sobre aquest arbre
case "${1:-}" in
  add)  incus-simplestreams add "${3:?Cal la imatge o els fitxers}" ;;
  list) incus-simplestreams list ;;
  *) echo "Ús: $0 add|list <arrel> [imatge]"; exit 1 ;;
esac

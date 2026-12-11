#!/usr/bin/env bash
# Crea o actualitza els perfils d'Incus a partir dels fitxers YAML d'una carpeta. Idempotent.
#   ./aplica-perfils.sh                 → tots els *.yaml d'aquesta carpeta
#   ./aplica-perfils.sh ../lab02-xarxa/perfils
# El nom del perfil és el nom del fitxer sense .yaml. Primer es validen TOTS els fitxers; si un
# té errors de sintaxi, no se n'aplica cap.
set -euo pipefail

CARPETA="${1:-$(dirname "$0")}"
shopt -s nullglob
fitxers=("$CARPETA"/*.yaml)
[ ${#fitxers[@]} -gt 0 ] || { echo "No hi ha cap .yaml a $CARPETA"; exit 1; }

# 1. Validació de la sintaxi YAML (python3 ja hi és a Ubuntu i AlmaLinux).
for f in "${fitxers[@]}"; do
  python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$f" \
    || { echo "Error de sintaxi a $f. No s'aplica res."; exit 1; }
done

# 2. Creació o actualització. `incus profile edit` també valida les claus al servidor.
for f in "${fitxers[@]}"; do
  nom=$(basename "$f" .yaml)
  if incus profile show "$nom" > /dev/null 2>&1; then
    accio="actualitzat"
  else
    incus profile create "$nom"
    accio="creat"
  fi
  incus profile edit "$nom" < "$f"
  echo "Perfil $nom $accio."
done

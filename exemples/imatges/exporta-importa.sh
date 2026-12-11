#!/usr/bin/env bash
# Alternativa al servidor d'imatges: exportar una imatge a fitxers i importar-la en una altra màquina
# (USB, carpeta compartida). Útil quan no hi ha el servidor del centre o no hi ha xarxa.
#   ./exporta-importa.sh exporta <àlies-o-empremta> <carpeta>
#   ./exporta-importa.sh importa <carpeta> <àlies-nou>
set -euo pipefail
case "${1:-}" in
  exporta)
    [ $# -eq 3 ] || { echo "Ús: $0 exporta <imatge> <carpeta>"; exit 1; }
    mkdir -p "$3"
    incus image export "$2" "$3/imatge"   # genera imatge.tar.xz (unificada) o dos fitxers
    sha256sum "$3"/imatge* > "$3/SHA256SUMS"
    echo "Exportada a $3 (amb SHA256SUMS). Copia la carpeta a l'altra màquina."
    ;;
  importa)
    [ $# -eq 3 ] || { echo "Ús: $0 importa <carpeta> <àlies>"; exit 1; }
    ( cd "$2" && sha256sum --check SHA256SUMS )   # verifica la integritat abans d'importar
    incus image import "$2"/imatge* --alias "$3"
    incus image info "$3" | grep -iE 'fingerprint|alias'
    ;;
  *) echo "Ús: $0 exporta|importa ..."; exit 1 ;;
esac

#!/usr/bin/env bash
# Recorregut per les ordres bàsiques d'Incus (pàgina «2 · Primers passos»).
# Es pot executar sencer (crea i esborra un contenidor «demo») o copiar les ordres una a una.
set -euo pipefail
IMATGE="${IMATGE:-images:ubuntu/26.04}"

incus launch "$IMATGE" demo              # crea i engega un contenidor
incus list demo                          # estat i adreça IP
incus exec demo -- bash -c 'id; hostname' # executa una ordre a dins
echo "hola" | incus file push - demo/root/hola.txt   # copia un fitxer cap a dins
incus file pull demo/etc/os-release -    # llegeix un fitxer de dins
incus snapshot create demo net           # instantània (abans d'un canvi arriscat)
incus exec demo -- rm -f /etc/os-release # "trenquem" alguna cosa
incus snapshot restore demo net          # i la restaurem
incus info demo | grep -iE 'memory|process' | head -3
incus stop demo
incus delete demo
echo "Fet. Repassa amb: incus --help"

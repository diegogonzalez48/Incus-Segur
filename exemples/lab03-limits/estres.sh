#!/usr/bin/env bash
# Lab 3 · s'executa DINS del contenidor. Intenta esgotar un recurs de manera controlada.
#   estres.sh cpu | memoria | processos
# Cada prova s'atura sola. No és una fork bomb: com a molt crea 300 processos i després els mata.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
command -v stress-ng > /dev/null || { apt-get update -q; apt-get -y -q install stress-ng; }

case "${1:-}" in
  cpu)
    echo "4 treballadors de CPU durant 30 s (el límit és 1 nucli)."
    stress-ng --cpu 4 --timeout 30s --metrics-brief
    ;;
  memoria)
    echo "Demana 512 MiB de memòria (el límit és 256 MiB)."
    # Quan el nucli mata el treballador per manca de memòria (OOM), stress-ng en torna a crear un.
    # Per això pot acabar dient «passed»: el que compta és què veu l'amfitrió (./lab3.sh observa).
    stress-ng --vm 1 --vm-bytes 512M --vm-keep --timeout 20s --metrics-brief || echo "stress-ng ha acabat amb error (codi $?)."
    free -m   # amb LXCFS, el contenidor veu el seu límit com a memòria total
    ;;
  processos)
    echo "Intenta crear 300 processos (el límit és 100)."
    python3 - <<'PY'
import os, signal, time
fills = []
try:
    for _ in range(300):
        pid = os.fork()
        if pid == 0:          # procés fill: espera i surt
            time.sleep(30)
            os._exit(0)
        fills.append(pid)
except OSError as error:
    print(f"fork ha fallat després de crear {len(fills)} processos: {error}")
else:
    print(f"S'han creat {len(fills)} processos sense cap error (no hi ha límit?)")
for pid in fills:
    os.kill(pid, signal.SIGKILL)
for pid in fills:
    os.waitpid(pid, 0)
PY
    ;;
  *) echo "Ús: $0 cpu|memoria|processos"; exit 1 ;;
esac

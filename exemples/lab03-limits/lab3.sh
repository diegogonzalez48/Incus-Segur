#!/usr/bin/env bash
# Laboratori 3 · Limitar i observar.
# Dos contenidors idèntics: «limitat» (amb el perfil limitat.yaml) i «lliure» (sense quotes).
#   ./lab3.sh up                      → els crea i hi copia estres.sh
#   ./lab3.sh estres <node> <prova>   → executa una prova (cpu, memoria, processos) dins d'un node
#   ./lab3.sh observa                 → què veu l'amfitrió: CPU, memòria, processos i esdeveniments OOM
#   ./lab3.sh down                    → ho esborra tot
set -euo pipefail
cd "$(dirname "$0")"
IMATGE="${IMATGE:-images:ubuntu/26.04}"
NODES=(limitat lliure)

existeix() { incus info "$1" > /dev/null 2>&1; }

up() {
  python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' limitat.yaml
  bash -n estres.sh
  incus profile show limitat > /dev/null 2>&1 || incus profile create limitat
  incus profile edit limitat < limitat.yaml
  existeix limitat || incus launch "$IMATGE" limitat --profile default --profile limitat < /dev/null
  existeix lliure  || incus launch "$IMATGE" lliure  --profile default < /dev/null
  for n in "${NODES[@]}"; do
    incus file push estres.sh "$n/root/estres.sh" --mode 0755
  done
  incus config show limitat --expanded | grep -E '^\s+limits\.'
}

observa() {
  local n
  for n in "${NODES[@]}"; do
    existeix "$n" || continue
    echo "── $n"
    incus info "$n" | grep -E 'CPU usage|Memory \(current\)|Memory \(peak\)|Processes' | sed 's/^ */   /'
    # El mateix, llegit directament del cgroup de l'amfitrió (cgroup v2).
    local cg="/sys/fs/cgroup/lxc.payload.$n"
    if [ -r "$cg/memory.events" ]; then
      echo "   memory.max = $(cat "$cg/memory.max")   pids.max = $(cat "$cg/pids.max")"
      echo "   esdeveniments OOM: $(grep -E '^oom_kill ' "$cg/memory.events" | awk '{print $2}')"
      echo "   pids.events: $(cat "$cg/pids.events")"
    fi
  done
  echo "── processos dels contenidors vistos des de l'amfitrió (UID desplaçat):"
  ps -eo user:12,pid,pcpu,rss,comm --sort=-pcpu | awk 'NR == 1 || $1 ~ /^1[0-9]{6}/' | head -8
}

case "${1:-}" in
  up)      up ;;
  estres)  [ $# -eq 3 ] || { echo "Ús: $0 estres <limitat|lliure> <cpu|memoria|processos>"; exit 1; }
           incus exec "$2" -- /root/estres.sh "$3" < /dev/null ;;
  observa) observa ;;
  down)    for n in "${NODES[@]}"; do if existeix "$n"; then incus delete --force "$n"; fi; done
           if incus profile show limitat > /dev/null 2>&1; then incus profile delete limitat; fi ;;
  *) echo "Ús: $0 up|estres <node> <prova>|observa|down"; exit 1 ;;
esac

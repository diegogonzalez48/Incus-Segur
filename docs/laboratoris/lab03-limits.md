# Lab 3 · Limitar i observar recursos

| Camp | Valor |
| --- | --- |
| **Objectiu** | Posar quotes de CPU, memòria i processos a un contenidor, provar d'esgotar-les i veure com ho conté l'amfitrió |
| **Màquines** | `limitat` (amb quotes) i `lliure` (sense), Ubuntu 26.04 |
| **Eines** | Incus (`limits.*`), stress-ng, cgroups v2 de l'amfitrió |
| **Carpeta** | [`exemples/lab03-limits`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/lab03-limits) |
| **RAM / disc** | ~0,5 GB / ~1 GB · **Durada** 2 h |

## Idea

Un contenidor sense límits pot esgotar la CPU, la memòria o la taula de processos de l'amfitrió i deixar
sense servei la resta: és una **denegació de servei** des de dins. Incus posa quotes amb les opcions
`limits.*`, que el nucli aplica amb **cgroups v2**. Compararem un contenidor `limitat` amb un de `lliure`.

```text
 limitat (limits.cpu/memory/processes)   vs   lliure (sense quotes)
        │ estres.sh cpu|memoria|processos            │
        └──────────── observa des de l'amfitrió ─────┘
```

## 1. Crear els dos contenidors

```bash
cd exemples/lab03-limits
./lab3.sh up
```

El perfil `limitat` aplica les quotes:

```yaml title="exemples/lab03-limits/limitat.yaml"
--8<-- "exemples/lab03-limits/limitat.yaml"
```

## 2. Provar d'esgotar cada recurs

El guió `estres.sh` s'executa **dins** del contenidor i intenta, de manera controlada, passar-se de la
quota. No és una fork bomb: com a molt crea 300 processos i després els mata.

```bash title="exemples/lab03-limits/estres.sh"
--8<-- "exemples/lab03-limits/estres.sh"
```

Compara el comportament dels dos contenidors:

```bash
./lab3.sh estres limitat processos   # fork falla cap als ~100 processos (el límit)
./lab3.sh estres lliure  processos   # arriba a crear-ne 300 sense problema

./lab3.sh estres limitat memoria     # el nucli mata el procés en passar de 256 MiB (OOM)
./lab3.sh estres limitat cpu         # 4 treballadors, però el contenidor només té 1 nucli
```

!!! note "Resultats reals observats"
    Amb `limits.processes: 100`, el fork del contenidor `limitat` falla després d'uns 93 processos
    (*Resource temporarily unavailable*), mentre que el `lliure` arriba als 300 sense error. Amb
    `limits.memory: 256MiB` i la memòria d'intercanvi desactivada, el pic de memòria del `limitat` es
    queda a 256 MiB (el nucli mata el treballador que es passa), mentre que el `lliure` arriba a més de
    500 MiB. Aquests valors els pots reproduir amb `./lab3.sh observa`.

## 3. Observar-ho des de l'amfitrió

```bash
./lab3.sh observa
```

Mostra, per a cada contenidor, el que diu `incus info` (CPU, memòria, processos) i el que es llegeix
directament al **cgroup de l'amfitrió** (`/sys/fs/cgroup/lxc.payload.<nom>/`): `memory.max`, `pids.max`,
els esdeveniments `oom_kill` i `pids.events`. Així veus que qui aplica el límit és el nucli de l'amfitrió,
no el contenidor.

!!! tip "El contenidor veu el seu límit com a total"
    Gràcies a LXCFS, dins del contenidor `free -m` mostra com a memòria total el **límit** (256 MiB), no
    la de la màquina. Això fa que programes com la JVM o bases de dades es dimensionin bé. És una
    diferència important respecte d'un contenidor «cru».

## 4. Per què això és seguretat

Sense límits, un sol contenidor (per error o per un atac) pot tombar tota la màquina i la resta
d'instàncies. És l'equivalent, a escala de contenidor, de les proves de DoS de C038. Posar `limits.*`
a tots els contenidors (ho fa el perfil `segur`) és una mesura de **disponibilitat**, la «A» de la
tríada CIA.

## Llista de comprovació

- [ ] El contenidor `limitat` no pot passar del límit de processos; el `lliure` sí.
- [ ] En demanar més memòria del límit, el nucli mata el procés al `limitat` (OOM) i al `lliure` no.
- [ ] `./lab3.sh observa` mostra `memory.max`, `pids.max` i els esdeveniments `oom_kill` des de l'amfitrió.
- [ ] Dins del `limitat`, `free -m` mostra 256 MiB com a total (LXCFS).
- [ ] He relacionat això amb la disponibilitat (la «A» de CIA) i amb les proves de DoS de C038.

## Reptes

1. Afegeix `limits.cpu.allowance` (p. ex. `10%`) al perfil `limitat` i mesura amb `stress-ng --cpu` la
   diferència entre limitar **nuclis** i limitar **percentatge de temps**.
2. Posa una quota de disc (`size` al dispositiu `root`, amb pool btrfs/zfs) i omple el disc amb `dd`
   dins del contenidor fins a topar-hi.
3. Fes un contenidor amb `limits.processes: 50` i comprova quants serveis de `systemd` hi caben abans
   que falli l'arrencada. Explica el compromís.
4. Llança els dos contenidors alhora fent `stress-ng --cpu` i observa, a l'amfitrió, com es reparteix la
   CPU segons els límits.

## Autoavaluació

??? question "Qui aplica realment el límit de memòria d'un contenidor?"
    El **nucli de l'amfitrió**, mitjançant cgroups v2. Incus només hi escriu els valors (`memory.max`,
    `pids.max`…). Per això els pots llegir a `/sys/fs/cgroup/lxc.payload.<nom>/` des de l'amfitrió.

??? question "Per què `limits.processes` protegeix contra una fork bomb?"
    Perquè limita el nombre de processos del contenidor: en arribar-hi, els `fork` fallen
    (*Resource temporarily unavailable*) i el contenidor no pot continuar creant processos fins a
    esgotar la taula de processos de tota la màquina.

??? question "Dins d'un contenidor amb `limits.memory: 256MiB`, quant diu `free -m` de memòria total?"
    256 MiB, no la de la màquina física: LXCFS fa que el contenidor vegi el seu límit com a total. Així
    els programes que es dimensionen segons la memòria «total» ho fan bé.

??? question "Quina propietat de la seguretat (CIA) defensen aquests límits?"
    La **disponibilitat**: eviten que un contenidor esgoti els recursos i deixi la màquina i la resta
    d'instàncies sense servei (una denegació de servei interna).

# 2 · Primers passos

Un cop Incus està instal·lat i inicialitzat, aquesta pàgina recorre les ordres del dia a dia. Totes són
al guió [`exemples/primers-passos/primers-passos.sh`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/primers-passos),
que pots executar sencer o anar copiant ordre a ordre.

## Crear i llistar

```bash
incus launch images:ubuntu/26.04 demo   # crea i engega (launch = init + start)
incus list                               # estat, IPv4 i tipus de totes les instàncies
incus list demo                          # només la que t'interessa
incus info demo                          # detall: memòria, processos, instantànies…
```

!!! tip "Contenidor o màquina virtual"
    Per defecte `launch` crea un **contenidor de sistema**. Per a una **VM**, afegeix `--vm`:
    `incus launch images:ubuntu/26.04 vm01 --vm`. La VM necessita virtualització per maquinari
    (KVM); a l'aula, dins de la VM de Vagrant, cal activar la virtualització niuada (annex A).

## Executar ordres i entrar-hi

```bash
incus exec demo -- bash -c 'id; hostname'   # executa una ordre concreta
incus exec demo -- bash                      # un intèrpret interactiu dins del contenidor
incus shell demo                             # el mateix, més curt
```

El `--` separa les opcions d'Incus de l'ordre que s'executa dins del contenidor.

## Copiar fitxers

```bash
echo "hola" | incus file push - demo/root/hola.txt   # de l'amfitrió cap a dins (per l'entrada estàndard)
incus file push config.conf demo/etc/app/config.conf # un fitxer local cap a dins
incus file pull demo/etc/os-release -                # de dins cap a la sortida estàndard
incus file pull demo/var/log/syslog ./syslog-demo    # de dins cap a un fitxer local
```

## Instantànies: la xarxa de seguretat

Abans de tocar res arriscat, fes una instantània; si surt malament, la restaures en segons.

```bash
incus snapshot create demo net        # instantània anomenada "net"
incus snapshot list demo
incus exec demo -- rm -f /etc/os-release   # "trenquem" alguna cosa
incus snapshot restore demo net       # torna a l'estat de la instantània
incus snapshot delete demo net
```

!!! warning "Les instantànies guarden memòria i disc"
    Si fas la instantània amb la instància engegada i l'opció d'estat (`--stateful`), es desa també la
    memòria, que pot contenir secrets. No les comparteixis a la lleugera i esborra-les quan no calguin.

## Aturar, engegar i esborrar

```bash
incus stop demo
incus start demo
incus restart demo
incus delete demo            # ha d'estar aturada; si no, --force
incus delete demo --force    # la para i l'esborra
```

## Configuració i límits

Cada instància té opcions de configuració (les mateixes que veurem als perfils):

```bash
incus config show demo              # tota la configuració
incus config get demo limits.memory
incus config set demo limits.memory 512MiB   # límit de memòria en calent
incus config device show demo       # dispositius (disc, xarxa…)
```

El recorregut complet, en un sol guió:

```bash title="exemples/primers-passos/primers-passos.sh"
--8<-- "exemples/primers-passos/primers-passos.sh"
```

## Autoavaluació

??? question "Quina diferència hi ha entre `incus launch` i `incus init`?"
    `init` crea la instància però no l'engega; `launch` fa les dues coses (`init` + `start`). `init` va
    bé quan vols configurar dispositius o opcions abans del primer arrencada.

??? question "Per què `incus exec demo -- bash -c 'id'` porta un `--`?"
    El `--` separa les opcions d'Incus de l'ordre que s'executarà dins del contenidor. Sense ell, Incus
    podria intentar interpretar les opcions de l'ordre interna com a seves.

??? question "Quan faries una instantània?"
    Just abans d'un canvi arriscat o d'una pràctica que pot deixar la màquina en mal estat: aplicar un
    bastionatge, provar una actualització, fer una prova d'atac. Si surt malament, `restore` i tornes a
    començar en segons.

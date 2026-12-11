# 4 · Perfils, cloud-init i laboratoris declaratius

Fins ara hem configurat instàncies a mà. Per muntar laboratoris **reproduïbles i versionables**, Incus
ofereix dues eines que combinen molt bé: els **perfils** (configuració reutilitzable) i **cloud-init**
(configuració del sistema en el primer arrencada). La regla d'or és la mateixa que a Vagrant-Segur: la
lògica viu en **fitxers declaratius i guions**, no en ordres soltes que ningú recorda.

## Perfils

Un perfil és un conjunt de configuració i dispositius amb nom, que s'aplica a una o més instàncies.
El perfil `default` ja existeix (hi ha la xarxa i el disc). Pots aplicar-ne **diversos** a una instància:
s'apliquen **en ordre** i **el darrer guanya**.

```bash
incus profile list
incus profile show default
incus launch images:ubuntu/26.04 c1 --profile default --profile segur
```

### El perfil «segur»: línia de base

Aquest perfil recull les mesures de seguretat que volem per defecte a tots els contenidors del
laboratori. El posem **després** de `default` perquè els seus valors tinguin preferència.

```yaml title="exemples/perfils/segur.yaml"
--8<-- "exemples/perfils/segur.yaml"
```

Punts clau (cada opció es tracta a fons a [xarxes](xarxes.md) i [seguretat](seguretat.md)):

- `security.privileged: "false"` i `security.idmap.isolated: "true"`: contenidor sense privilegis i amb
  un rang d'UID/GID propi, aïllat de la resta.
- `limits.cpu`, `limits.memory`, `limits.processes`: quotes contra la denegació de servei ([Lab 3](laboratoris/lab03-limits.md)).
- `security.ipv4_filtering` i `security.port_isolation` al dispositiu de xarxa: el contenidor no pot
  falsejar adreces ni parlar directament amb els veïns.

## cloud-init: configurar en crear

Amb una imatge de la variant **`/cloud`**, pots passar-li a `cloud-init` què ha de fer en el primer
arrencada (paquets, fitxers, ordres) mitjançant les claus de configuració `cloud-init.user-data` i
`cloud-init.network-config`. Aquest perfil munta un Nginx prudent:

```yaml title="exemples/perfils/web-cloud-init.yaml"
--8<-- "exemples/perfils/web-cloud-init.yaml"
```

```bash
incus launch images:ubuntu/26.04/cloud web \
  --profile default --profile segur --profile web-cloud-init
incus exec web -- cloud-init status --wait    # espera que acabi la configuració
```

!!! warning "cloud-init només amb la variant /cloud"
    Si fas servir una imatge `default` (sense cloud-init), les claus `cloud-init.*` s'ignoren i la màquina
    arrenca sense configurar. Comprova sempre que l'àlies acaba en `/cloud`.

## Crear i versionar perfils

El guió [`exemples/perfils/aplica-perfils.sh`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/perfils)
crea o actualitza tots els perfils d'una carpeta, validant-los primer. Això et permet tenir els perfils
en **fitxers YAML dins de Git** i aplicar-los amb una ordre:

```bash title="exemples/perfils/aplica-perfils.sh"
--8<-- "exemples/perfils/aplica-perfils.sh"
```

```bash
cd exemples/perfils
./aplica-perfils.sh        # crea/actualitza segur.yaml, web-cloud-init.yaml…
```

!!! tip "Laboratoris declaratius"
    Amb perfils en YAML, un guió que els aplica i cloud-init per configurar cada node, tot el laboratori
    queda descrit en fitxers de text versionats. És el mateix esperit dels Vagrantfiles de Vagrant-Segur,
    i la base del [Lab 2](laboratoris/lab02-xarxa.md). Si demà canvies Incus per una altra eina, la
    lògica (els guions de bastionatge i la configuració) no es perd.

## Autoavaluació

??? question "Apliques `default` i `segur` a una instància, i tots dos fixen `limits.memory`. Quin val?"
    El del perfil que vagi **últim** a la línia d'ordres (`--profile default --profile segur` → el de
    `segur`). Els perfils s'apliquen en ordre i el darrer guanya. Per això posem `segur` després de
    `default`.

??? question "Has llançat un contenidor amb `cloud-init.user-data` però no s'ha instal·lat res. Què mires?"
    Que la imatge sigui de la variant `/cloud` (si és `default`, cloud-init no hi és i les claus
    s'ignoren) i l'estat amb `incus exec … -- cloud-init status --long`, que mostra els errors.

??? question "Per què val la pena tenir els perfils en fitxers YAML dins de Git?"
    Perquè el laboratori queda descrit de manera reproduïble i revisable: pots veure l'historial de
    canvis, revertir, i tornar a crear exactament el mateix entorn en una altra màquina amb una ordre.

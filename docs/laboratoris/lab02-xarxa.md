# Lab 2 · Xarxa WAN/LAN/DMZ amb contenidors

| Camp | Valor |
| --- | --- |
| **Objectiu** | Reproduir amb contenidors Incus la topologia WAN/LAN/DMZ de 0378, amb un tallafocs nftables, i comprovar-ne la política i l'aïllament des de l'atacant |
| **Màquines** | `fw01`, `web01`, `pc01` (Ubuntu 26.04) i `atacant` (al laboratori real, Kali) |
| **Eines** | Incus (perfils, xarxes, ACL, cloud-init), nftables, Nginx, Nmap |
| **Carpeta** | [`exemples/lab02-xarxa`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/lab02-xarxa) |
| **RAM / disc** | ~1 GB / ~2 GB · **Durada** 3 h |

!!! warning "Compromís ètic"
    Nmap i les eines ofensives només es fan servir contra les màquines d'aquest laboratori. Els tres
    segments són ponts **sense sortida i sense adreça a l'amfitrió**: no arriben ni a la VM ni a l'aula.

## Topologia

```text
          lab2-wan 10.0.0.0/24                        lab2-dmz 172.16.0.0/24
  atacant (.66) ─────────── (.2) fw01 (.1) ─────────── web01 (.10)  Nginx
                                  │ (.1)
                           lab2-lan 192.168.10.0/24
                                  │
                              pc01 (.20)
```

| Origen → destinació | Permès | Per què |
| --- | --- | --- |
| LAN → DMZ | SSH, HTTP, HTTPS, ping | Els usuaris interns administren i fan servir la web |
| WAN → DMZ | HTTP, HTTPS | La web és pública, la resta no |
| WAN → LAN | Res | La xarxa interna no s'exposa |
| DMZ → LAN | Res | Si la web cau en mans d'un atacant, no pot saltar a la LAN |
| Qualsevol → fw01 | SSH només des de la LAN | El tallafocs és un actiu crític |

A més dels tres segments, cada node té una pota a una xarxa de **gestió** amb NAT (`lab2-gestio`) només
per instal·lar paquets, com l'adaptador NAT de Vagrant. Hi posem **aïllament de port** i una **ACL**
perquè els nodes no es puguin parlar per aquesta via ni sortir cap a xarxes privades.

## 1. Aixecar el laboratori

```bash
cd exemples/lab02-xarxa
./lab2.sh up         # crea xarxes, ACL, perfils i nodes, i els configura (idempotent)
./lab2.sh estat      # nodes, adreces i memòria
```

L'orquestrador valida els YAML i els guions abans de res, i és idempotent:

```bash title="exemples/lab02-xarxa/lab2.sh"
--8<-- "exemples/lab02-xarxa/lab2.sh"
```

Els segments es creen com a **ponts sense adreça a l'amfitrió** (`ipv4.address=none`): l'únic camí entre
WAN, LAN i DMZ passa per `fw01`. L'adreçament de cada node el posa cloud-init:

```yaml title="exemples/lab02-xarxa/nodes/fw01.yaml"
--8<-- "exemples/lab02-xarxa/nodes/fw01.yaml"
```

El perfil base dona la pota de gestió amb aïllament, els límits i la seguretat:

```yaml title="exemples/lab02-xarxa/perfils/lab2-base.yaml"
--8<-- "exemples/lab02-xarxa/perfils/lab2-base.yaml"
```

## 2. El tallafocs

`fw01` és un contenidor sense privilegis que fa d'encaminador i tallafocs amb nftables. L'encaminament
(`ip_forward`) és una opció de l'espai de noms de xarxa: el contenidor la pot activar sense tocar
l'amfitrió.

```bash title="exemples/lab02-xarxa/provision/fw01.sh"
--8<-- "exemples/lab02-xarxa/provision/fw01.sh"
```

Punts clau:

- **Política per defecte `drop`** a `input` i `forward`: tot el que no està permès, es descarta.
- `ct state established,related accept`: les respostes de connexions permeses tornen sense regles
  addicionals. Per això la LAN pot obrir connexions a la DMZ, però la DMZ no en pot obrir cap a la LAN.
- `nft -c -f` comprova la sintaxi **abans** d'aplicar.

El servidor web també té una configuració prudent (sense anunciar la versió):

```bash title="exemples/lab02-xarxa/provision/web01.sh"
--8<-- "exemples/lab02-xarxa/provision/web01.sh"
```

## 3. Comprovar la política i l'aïllament

```bash
./lab2.sh prova
```

Aquesta ordre executa un bloc de comprovacions i diu `[OK]` o `[ERROR]` per a cadascuna: que la LAN
arriba a la DMZ per HTTP i SSH, que l'atacant (WAN) només veu el 80 de la DMZ i res de la LAN ni del
tallafocs, que la DMZ no pot obrir res cap a la LAN (servidor compromès), i que per la xarxa de gestió
els nodes no es veuen (aïllament de port) ni arriben a l'amfitrió (ACL).

Si vols fer-ho a mà, per exemple:

```bash
incus exec pc01    -- curl -sI http://172.16.0.10 | head -1    # 200 OK des de la LAN
incus exec atacant -- nmap -sS -Pn -p 22,80,443 172.16.0.10    # només 80 obert des de la WAN
incus exec atacant -- nmap -sS -Pn -p 22   192.168.10.20       # la LAN, inaccessible
incus exec web01   -- nc -z -w3 192.168.10.20 22               # la DMZ no salta a la LAN
```

!!! note "El registre del tallafocs dins d'un contenidor"
    Les regles `log prefix` de nftables escriuen al registre del **nucli**, que és de l'amfitrió. Dins
    del contenidor `fw01` pot ser que `journalctl -k` no mostri res. Per veure els paquets descartats,
    mira el registre del nucli **a la VM amfitriona** (`sudo journalctl -k | grep 'fw01 '`). És la
    mateixa frontera contenidor/amfitrió del Lab 1.

## 4. Comparació amb el Lab 4 de Vagrant-Segur

El [Lab 4 de Vagrant-Segur](https://diegogonzalez48.github.io/Vagrant-Segur/laboratoris/lab04-xarxa/)
munta la **mateixa topologia** amb VM de VirtualBox. Compara-les:

| | Vagrant (VM VirtualBox) | Incus (contenidors) |
| --- | --- | --- |
| RAM per node | ~1 GB (4 GB total) | desenes de MB (~1 GB total) |
| Temps d'arrencada | minuts | segons |
| Aïllament | **fort** (nucli propi) | nucli compartit (sense privilegis) |
| Quan el prefereixes | codi hostil, un altre nucli | laboratoris ràpids i barats |

!!! tip "La lliçó"
    Els contenidors et donen el mateix exercici de xarxa amb una fracció dels recursos i molt més
    ràpid. Però comparteixen el nucli: per a proves que necessiten aïllament fort (o un nucli diferent),
    la VM de Vagrant segueix sent la bona opció. Les dues eines es complementen.

## 5. Esborrar

```bash
./lab2.sh down       # esborra nodes, perfils, ACL i xarxes del laboratori
```

## Llista de comprovació

- [ ] Des de `pc01` arribo per HTTP i SSH a `web01`.
- [ ] Des de `atacant` només veig el port 80 obert a `web01` i res de la LAN ni del tallafocs.
- [ ] Des de `web01` no puc obrir connexions cap a la LAN.
- [ ] Per la xarxa de gestió, els nodes no es veuen entre ells ni arriben a l'amfitrió.
- [ ] `./lab2.sh prova` dona totes les comprovacions correctes.
- [ ] He comparat RAM i temps d'arrencada amb el Lab 4 de Vagrant-Segur.

## Reptes

1. **HTTPS a la DMZ**: genera un certificat amb la CA interna del curs i configura Nginx al 443.
   Comprova amb `nmap --script ssl-enum-ciphers -p 443 172.16.0.10` des de l'atacant.
2. **NAT de sortida**: fes que la LAN surti a la «WAN» emmascarada darrere de `fw01` amb una taula `nat`
   i `masquerade`. Comprova-ho amb `tcpdump` a l'atacant.
3. **ACL d'Incus en lloc de nftables**: substitueix part de la política de `fw01` per ACL d'Incus
   aplicades als segments i compara els dos enfocaments (qui filtra on).
4. **Projectes**: crea el mateix laboratori dins d'un projecte per alumne i comprova que no es trepitgen.

## Autoavaluació

??? question "Per què els segments WAN, LAN i DMZ són ponts sense adreça a l'amfitrió?"
    Perquè així l'amfitrió no forma part de cap dels segments ni hi encamina: les instàncies només es
    connecten entre elles i l'únic camí entre segments és `fw01`. És l'equivalent a les xarxes internes
    de VirtualBox.

??? question "Treus `ct state established,related accept` de la cadena forward. Què passa?"
    Les respostes de `web01` cap a `pc01` es descartarien (no hi ha cap regla DMZ → LAN) i cap connexió
    funcionaria, ni tan sols les permeses, perquè només passaria el primer paquet i no la tornada.

??? question "Per què al laboratori no veus el registre del tallafocs dins de `fw01`?"
    Perquè `log` de nftables escriu al registre del nucli, que és de l'amfitrió. Els paquets descartats
    es veuen al `journalctl -k` de la VM amfitriona, no dins del contenidor.

??? question "Quan triaries la versió de Vagrant d'aquest laboratori i quan la d'Incus?"
    La d'Incus per a un laboratori ràpid i barat de xarxa i tallafocs (el cas habitual). La de Vagrant
    quan necessitis aïllament fort o un nucli diferent, perquè les VM no comparteixen el nucli.

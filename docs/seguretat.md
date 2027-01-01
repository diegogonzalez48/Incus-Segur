# 6 · Seguretat d'Incus

Aquesta és la pàgina més important de la guia. Incus és una eina excel·lent per fer laboratoris de
seguretat, però també és **una superfície d'atac**: executa instàncies que comparteixen el nucli de
l'amfitrió, obre una API i descarrega imatges de tercers. Aquí tens el model d'amenaces i la llista de
comprovació.

## La idea central: contenidor sense privilegis

[![El root de dins és l'usuari 1000000 a l'amfitrió](assets/images/sense-privilegis.svg){ width="800" loading=lazy }](assets/images/sense-privilegis.svg)

Un contenidor **sense privilegis** s'executa dins d'un **espai de noms d'usuari**: el root de dins (UID 0)
es correspon amb un **UID normal i sense privilegis a l'amfitrió** (p. ex. 1000000). Un root dins del
contenidor, a l'amfitrió, és un don ningú.

```bash
incus exec c1 -- cat /proc/self/uid_map
#          0    1000000 1000000000      ← UID 0 de dins → UID 1000000 de l'amfitrió
```

Un contenidor **privilegiat** (`security.privileged=true`) **no** fa aquest mapatge: el root de dins és
el root de l'amfitrió. Per això és perillós, i al [Lab 4](laboratoris/lab04-privilegiat.md) es demostra
com un contenidor privilegiat pot comprometre l'amfitrió i un de sense privilegis no.

Opcions relacionades:

| Opció | Valor segur | Què fa |
| --- | --- | --- |
| `security.privileged` | `false` (per defecte) | Contenidor sense privilegis (root mapat) |
| `security.idmap.isolated` | `true` | Cada contenidor rep un rang d'UID/GID propi i diferent dels altres |
| `security.nesting` | `false` | No permet contenidors (Docker/Incus) dins del contenidor |

## Model d'amenaces

| Actiu | Amenaça | Com passa | Mesura |
| --- | --- | --- | --- |
| Amfitrió | Escapament a root | Contenidor **privilegiat** compromès | `security.privileged=false` (per defecte); si cal root, una **VM** |
| Amfitrió | Escapament des de contenidor niuat | `security.nesting=true` amb Docker a dins mal configurat | Evitar `nesting` llevat que calgui; aïllar amb idmap |
| Amfitrió | Lectura del disc de l'amfitrió | Dispositiu `disk` amb `source=/` (el pot afegir qui tingui incus-admin) | Tractar `incus-admin` com a root; no muntar camins de l'amfitrió |
| Amfitrió | Denegació de servei | Un contenidor esgota CPU, memòria o PID | `limits.cpu`, `limits.memory`, `limits.processes` ([Lab 3](laboratoris/lab03-limits.md)) |
| Instància | Un atacant salta entre contenidors | Mateix pont sense filtratge | `security.port_isolation`, `*_filtering`, ACL ([xarxes](xarxes.md)) |
| Instància | Suplantació d'IP/MAC | Veí maliciós al mateix pont | `security.ipv4_filtering`/`ipv6_filtering`/`mac_filtering` |
| Imatge | Imatge manipulada | Font no fiable o sense verificar | Servidor oficial o del centre per HTTPS; verificar l'empremta SHA-256 |
| API | Accés remot no autoritzat | `core.https_address` obert sense control | Mantenir-la tancada; si s'obre, certificats o OIDC i tallafocs |
| Separació | Un alumne veu o toca les instàncies d'un altre | Tots al mateix projecte | **Projectes** per separar alumnes o grups |
| Xarxa | Un atac surt del laboratori | Proves en una xarxa amb sortida | Xarxes **sense NAT** i sense adreça a l'amfitrió |

## Accés remot a l'API: tancat per defecte

L'API d'Incus **no** escolta per xarxa si no ho demanes. Obrir-la és fixar `core.https_address`. Si ho
fas (per exemple per gestionar un servidor del centre), autentica els clients i limita qui hi arriba:

| Mètode d'autenticació | Quan |
| --- | --- |
| **Certificats TLS de client** | El client genera un certificat i l'afegeixes a la confiança del servidor |
| **Testimonis (tokens)** | Un testimoni d'un sol ús per afegir un client nou |
| **OIDC** | Integració amb un proveïdor d'identitat (SSO) del centre |

```bash
# Només si saps què fas: obre l'API a una adreça concreta i limita-la amb el tallafocs.
incus config set core.https_address 10.200.0.1:8443
incus config trust add alumne --name portàtil-alumne   # genera un testimoni per al client
```

!!! danger "incus-admin = root"
    Qualsevol membre del grup `incus-admin` pot fer que Incus munti el disc de l'amfitrió en un contenidor
    privilegiat i llegir-ne `/etc/shadow`. Per tant, ser-hi equival a tenir **root a la màquina**. Dona
    aquest accés només a qui confiaries el root, i per separar alumnes fes servir **projectes**, no comptes
    al grup incus-admin.

## Projectes: separar alumnes

Un **projecte** és un espai aïllat d'instàncies, perfils i xarxes. Van bé per separar alumnes o grups a
la mateixa màquina sense que es trepitgin.

```bash
incus project create alumne-01
incus project switch alumne-01
incus launch images:ubuntu/26.04 c1    # viu dins del projecte alumne-01
incus project list
```

## Nucli compartit: contenidor o VM

Recorda la línia vermella: un contenidor **comparteix el nucli** de l'amfitrió. Per molt sense privilegis
que sigui, una vulnerabilitat del nucli el pot afectar. Quan necessites **aïllament fort** (provar codi
realment hostil, un altre nucli, mòduls) fes servir una **màquina virtual** (`--vm`), que té el seu propi
nucli, a canvi de més recursos.

## Llista de comprovació

- [ ] Els contenidors són **sense privilegis** (`security.privileged=false`, el valor per defecte).
- [ ] `security.idmap.isolated=true` als contenidors que han de quedar aïllats entre ells.
- [ ] `security.nesting` només actiu on de debò calgui.
- [ ] Límits de `limits.cpu`, `limits.memory` i `limits.processes` posats.
- [ ] Les xarxes de proves d'atac **no** tenen NAT ni adreça a l'amfitrió.
- [ ] `security.port_isolation` i `*_filtering` als NIC que comparteixen pont amb instàncies no fiables.
- [ ] Les imatges vénen d'un servidor oficial o del centre, per HTTPS, i se'n verifica l'empremta.
- [ ] L'API remota està **tancada** (`core.https_address` sense definir) o, si s'obre, amb certificats/OIDC.
- [ ] Al grup `incus-admin` només hi ha qui pot tenir root a la màquina; els alumnes se separen amb **projectes**.
- [ ] Per a codi realment hostil o que necessita un altre nucli, es fa servir una **VM**, no un contenidor.
- [ ] Incus, LXC i el nucli de l'amfitrió estan actualitzats (branca LTS).

## Autoavaluació

??? question "Un alumne aconsegueix ser root dins d'un contenidor sense privilegis. Què pot fer a l'amfitrió?"
    A l'amfitrió segueix sent un usuari normal i sense privilegis (per exemple l'UID 1000000). No pot
    llegir fitxers de root de l'amfitrió ni administrar la màquina. Això és el que aporta el contenidor
    sense privilegis.

??? question "Per què `security.privileged=true` és perillós?"
    Perquè llavors el root del contenidor **és** el root de l'amfitrió (no hi ha mapatge d'UID). Un
    escapament o un dispositiu mal posat li dona control de la màquina real. Només s'hauria de fer servir
    en casos molt concrets i controlats.

??? question "Vols provar programari potencialment hostil que podria explotar el nucli. Contenidor o VM?"
    Una **VM**: té el seu propi nucli, així que una vulnerabilitat del nucli del codi hostil no afecta
    l'amfitrió. Un contenidor comparteix el nucli i no et protegeix d'això.

??? question "Com separes tres alumnes a la mateixa màquina sense afegir-los tots a incus-admin?"
    Amb **projectes**: cada alumne treballa al seu projecte, amb les seves instàncies, perfils i xarxes
    aïllats. Afegir-los tots a `incus-admin` els donaria, de fet, root a la màquina compartida.

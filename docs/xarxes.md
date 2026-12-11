# 5 · Xarxes i aïllament

L'aïllament de xarxa és la meitat de la feina en un laboratori de ciberseguretat: cal que l'atacant,
la víctima i el tallafocs es vegin entre ells però **no arribin ni a l'amfitrió ni a l'aula**. Aquesta
pàgina explica els tipus de xarxa d'Incus i els mecanismes d'aïllament.

## Ponts gestionats

El tipus de xarxa habitual és el **pont gestionat** (`bridge`). Incus hi posa DHCP i DNS (amb `dnsmasq`)
i, opcionalment, NAT per donar sortida a Internet.

```bash
incus network create provadhcp ipv4.address=10.123.0.1/24 ipv4.nat=true ipv6.address=none
incus network list
incus network show provadhcp
incus network edit provadhcp      # edició completa en YAML
```

| Opció | Què fa |
| --- | --- |
| `ipv4.address` | Adreça del pont (passarel·la) i mida de la subxarxa; `none` = cap adreça |
| `ipv4.nat` | `true` dona sortida a Internet (emmascarament); `false` deixa la xarxa sense sortida |
| `ipv4.dhcp` | DHCP per als clients (actiu per defecte quan hi ha adreça) |
| `ipv6.address` | Igual per a IPv6; al laboratori el posem a `none` |

## Xarxes sense sortida (aïllades)

Per a un segment que **no ha d'arribar enlloc** (ni a Internet ni a l'amfitrió), es crea el pont sense
NAT. I si tampoc vols que l'amfitrió hi encamini, sense adreça (`ipv4.address=none`): queda un pont de
**nivell 2 pur** que només connecta les instàncies entre elles.

```bash
# Segment aïllat amb adreça (l'amfitrió hi és, però no dona sortida).
incus network create aillada ipv4.address=10.210.0.1/24 ipv4.nat=false ipv6.address=none
# Segment de nivell 2 sense amfitrió (com una xarxa interna de VirtualBox).
incus network create l2 ipv4.address=none ipv6.address=none
```

Aquesta és la base de la topologia del [Lab 2](laboratoris/lab02-xarxa.md): els segments WAN, LAN i DMZ
són ponts **sense adreça a l'amfitrió**, i l'únic camí entre ells passa pel contenidor tallafocs `fw01`.

## ACL de xarxa d'Incus

Les **llistes de control d'accés (ACL)** d'Incus permeten definir regles de permís/denegació i aplicar-les
a una xarxa o a una interfície concreta, sense haver d'escriure nftables a mà.

```bash
incus network acl create nomes-internet
incus network acl rule add nomes-internet egress action=reject \
  destination=10.0.0.0/8,172.16.0.0/12,192.168.0.0/16
incus network acl rule add nomes-internet egress action=allow
incus network set incusbr0 security.acls=nomes-internet
incus network acl show nomes-internet
```

Propietats d'una regla: `action` (`allow`, `reject`, `drop`), `state` (`enabled`, `disabled`, `logged`),
`source`/`destination` (CIDR), `protocol` (`tcp`, `udp`, `icmp4`, `icmp6`), `destination_port`/`source_port`.

!!! warning "El que has de saber de les ACL en ponts"
    - **El trànsit que no casa amb cap regla es rebutja per defecte.** Si poses una ACL només amb una
      regla de denegació, la resta també queda bloquejada.
    - En un **pont**, les ACL filtren el trànsit **entre el pont i l'exterior**, no el trànsit **entre
      contenidors del mateix pont**. Per aïllar veïns del mateix pont, fes servir `security.port_isolation`
      o el filtratge per NIC.
    - Els serveis de base (DHCP, DNS cap al mateix Incus) s'avaluen **abans** de les ACL: no els pots
      bloquejar amb una ACL.
    - Les connexions ja establertes es permeten abans que les ACL. En instàncies no fiables que comparteixen
      pont, activa `security.ipv4_filtering`/`security.ipv6_filtering`.
    - Les ACL en ponts necessiten el tallafocs **nftables** (a Incus 7.0 ja és l'únic; `xtables` s'ha retirat).

## Filtratge i aïllament a la interfície (NIC)

Al dispositiu de xarxa d'una instància (el `nic`) pots posar opcions de seguretat que **no s'hereten** de
la xarxa, de manera que les fixes per instància:

| Opció del NIC | Què impedeix |
| --- | --- |
| `security.mac_filtering` | Que la instància falsegi la MAC d'una altra |
| `security.ipv4_filtering` | Que falsegi la IPv4 (activa també el filtratge de MAC) |
| `security.ipv6_filtering` | Igual per a IPv6 |
| `security.port_isolation` | Que parli amb altres NIC del mateix pont que també tinguin aïllament de port |
| `security.acls` | Aplica ACL directament a aquesta interfície |

```bash
incus config device override c1 eth0 \
  security.ipv4_filtering=true security.port_isolation=true
```

!!! example "Per què ho fem servir al Lab 2"
    Al [Lab 2](laboratoris/lab02-xarxa.md), tots els nodes tenen una pota a una xarxa de **gestió** amb
    NAT només per instal·lar paquets. Hi posem `security.port_isolation=true` perquè **no es puguin
    parlar per aquella xarxa** (el trànsit entre segments ha de passar pel tallafocs) i una **ACL** que
    impedeix que surtin cap a xarxes privades (l'amfitrió, l'aula). Les dues coses es comproven de debò
    al guió del laboratori.

## Veure què passa

```bash
incus network list
incus network info incusbr0           # estat i comptadors
incus network acl show-log nomes-internet   # trànsit registrat (regles amb state=logged)
```

## Autoavaluació

??? question "Vols un segment que connecti dos contenidors i res més, ni tan sols l'amfitrió. Com el crees?"
    Com un pont sense adreça: `incus network create l2 ipv4.address=none ipv6.address=none`. Sense adreça
    a l'amfitrió, és un pont de nivell 2 que només uneix les instàncies, com una xarxa interna de VirtualBox.

??? question "Poses una ACL amb una sola regla `egress reject` a 10.0.0.0/8. Un contenidor encara surt a Internet?"
    Sí, perquè el que no casa cap regla es rebutja… però només si no hi ha una regla `allow` final. Amb
    només la regla de rebuig, de fet quedaria **tot** bloquejat (el rebuig per defecte). Cal afegir una
    regla `egress allow` per a la resta.

??? question "Dos contenidors al mateix pont `incusbr0`. Una ACL al pont els impedeix parlar entre ells?"
    No: en un pont, les ACL filtren el trànsit entre el pont i l'exterior, no entre contenidors del
    mateix pont. Per aïllar-los, fes servir `security.port_isolation` o el filtratge aplicat al NIC.

??? question "Per què activem `security.ipv4_filtering` en nodes no fiables que comparteixen pont?"
    Per impedir que una instància falsegi l'adreça IP (o MAC) d'una altra. Com que les connexions
    establertes es permeten abans que les ACL i el seguiment de connexions és de tot l'amfitrió, sense
    aquest filtratge un veí maliciós podria fer-se passar per un altre.

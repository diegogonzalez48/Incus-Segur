# Incus segur

Guia pràctica per aprendre **Incus** de zero, pensant sempre en la **ciberseguretat**. Incus gestiona
**contenidors de sistema**, **contenidors d'aplicació (OCI)** i **màquines virtuals** des d'una sola eina.
Tots els exemples fan servir sistemes amb suport llarg: **Ubuntu 26.04 LTS** i **AlmaLinux 10**. CFGS ASIX,
perfil professional en ciberseguretat. Curs 2026-27. És la continuació de la guia
[Vagrant segur](https://diegogonzalez48.github.io/Vagrant-Segur/).

!!! info "Què és Incus, en una frase"
    Incus és un gestor de contenidors i màquines virtuals per a Linux: amb una sola ordre
    (`incus launch`) crea una instància a partir d'una imatge, la connecta a la xarxa i la deixa a punt.
    A diferència de Docker, un **contenidor de sistema** d'Incus es comporta com una màquina completa
    (té `systemd`, serveis i usuaris), però comparteix el nucli de l'amfitrió.

```text
 imatge ─► incus launch ─► instància (contenidor o VM) ─► xarxa ─► perfil/cloud-init ─► laboratori
 (images: o centre)        (comparteix el nucli, o no)
```

!!! warning "Incus només funciona en amfitrions Linux"
    Els PC de l'aula tenen Windows 11 amb VirtualBox. La via principal per a l'alumnat és
    **Vagrant + Incus**: Vagrant aixeca una VM Ubuntu 26.04 i, a dins, Incus crea els nodes del
    laboratori. Ho tens a l'[annex A](annexos/vagrant.md). En amfitrions Ubuntu 26.04 o AlmaLinux 10
    es fa servir la via nativa de la [instal·lació](installacio.md).

## Per què aprendre Incus des de la seguretat

- **Contenidors sense privilegis per defecte**: el root de dins no és el root de l'amfitrió. Aquest és
  el primer mecanisme de seguretat i el veuràs demostrat al [Lab 4](laboratoris/lab04-privilegiat.md).
- **Laboratoris reproduïbles i barats**: un contenidor de sistema arrenca en segons i ocupa desenes de
  MB, no GB. Pots muntar la topologia WAN/LAN/DMZ de 0378 amb quatre contenidors en un PC modest.
- **Aïllament declarat**: xarxes sense sortida, ACL, límits de recursos i projectes per separar
  alumnes queden escrits en fitxers que es poden revisar i versionar amb Git.
- **Model d'amenaces clar**: el nucli és compartit. Saber què protegeix un contenidor i què no (i quan
  cal una VM) és part de l'ofici.

## Ruta d'aprenentatge

| Pas | Pàgina | Què aprens | Temps |
| --- | --- | --- | --- |
| 0 | [Incus el 2026](context-2026.md) | Què és, origen (fork de LXD), llicència, LTS; quan triar Incus, Vagrant, Docker o Proxmox | 20 min |
| 1 | [Instal·lació segura](installacio.md) | Ubuntu 26.04 i AlmaLinux 10, `incus admin init` opció per opció | 40 min |
| 2 | [Primers passos](primers-passos.md) | `launch`, `list`, `exec`, `file`, `snapshot`, `config` | 45 min |
| 3 | [Imatges](imatges.md) | El servidor `images:`, variants `/cloud`, verificació i servidor propi | 45 min |
| 4 | [Perfils i cloud-init](perfils-cloud-init.md) | Perfils, laboratoris declaratius en YAML i versionar-los | 45 min |
| 5 | [Xarxes i aïllament](xarxes.md) | Ponts, xarxes sense sortida, ACL, filtratge i aïllament | 1 h |
| 6 | [Seguretat d'Incus](seguretat.md) | Model d'amenaces i llista de comprovació | 45 min |
| Lab 1 | [Bastionatge amb Ansible](laboratoris/lab01-bastionatge.md) | Ubuntu i AlmaLinux, Lynis/OpenSCAP | 2 h |
| Lab 2 | [Xarxa WAN/LAN/DMZ](laboratoris/lab02-xarxa.md) | nftables, Nginx, Nmap i comparació amb Vagrant | 3 h |
| Lab 3 | [Limitar i observar](laboratoris/lab03-limits.md) | Quotes de CPU, memòria i PID contra la DoS | 2 h |
| Lab 4 | [Privilegiat vs no privilegiat](laboratoris/lab04-privilegiat.md) | Per què un privilegiat compromet l'amfitrió | 2 h |

!!! tip "Com fer servir aquest web"
    - Cada pàgina acaba amb una **autoavaluació** (preguntes desplegables) i els laboratoris amb una
      **llista de comprovació** i **reptes**.
    - Tot el codi que veus és a la carpeta [`exemples/`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples)
      i és **el mateix fitxer**: el web l'inclou directament. Descarrega el repositori i treballa des de
      cada carpeta.
    - Els blocs amb pestanyes separen **Ubuntu** i **AlmaLinux** quan les ordres canvien.

## Recursos que necessitaràs

| Laboratori | Nodes | RAM aproximada | Disc |
| --- | --- | --- | --- |
| Lab 1 · Bastionatge | 1–2 contenidors | ~256 MB cadascun | ~1 GB |
| Lab 2 · WAN/LAN/DMZ | 4 contenidors | ~1 GB en total | ~2 GB |
| Lab 3 · Límits | 2 contenidors | ~0,5 GB | ~1 GB |
| Lab 4 · Privilegiat | 2 contenidors | ~0,5 GB | ~1 GB |

Amb **Vagrant + Incus** a l'aula, la Vma amfitriona recomanada és de **4 GB** de RAM (6 GB si fas servir
VM d'Incus amb virtualització niuada). El PC de referència de l'aula té 8–16 GB de RAM.

!!! warning "Compromís ètic"
    Les eines d'atac (Nmap, Kali) només es fan servir contra les màquines del **teu** laboratori i dins
    de xarxes internes. Escanejar la xarxa del centre o d'altres persones no està permès.

## Versions de referència (desembre de 2026)

| Programari | Versió | Notes |
| --- | --- | --- |
| Incus | 7.0 LTS | Suport fins al juny de 2031; a Ubuntu 26.04 via Zabbly |
| Incus (Ubuntu 26.04) | 6.0 LTS | Paquet natiu de la distribució (branca 6.0 LTS) |
| Ubuntu | 26.04 LTS | Amfitrió i imatges |
| AlmaLinux | 10 | Amfitrió i imatges; Incus pel COPR de la comunitat |
| Vagrant / VirtualBox | 2.4.9 / 7.2 | Només per aixecar la VM amfitriona a l'aula |

!!! note "Llicència i autoria"
    Material docent de Diego González (curs 2026-27), amb llicència [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.ca). Les marques són dels seus propietaris.

# Incus el 2026: què és i quan triar-lo

Abans de començar val la pena situar l'eina: d'on surt, com es manté i en quins casos és la millor opció
davant de Vagrant, Docker o Proxmox.

## Què és Incus

Incus és un **gestor de contenidors de sistema, contenidors d'aplicació i màquines virtuals** per a
Linux, amb una API REST completa i un flux de treball basat en imatges. Des d'una sola eina pots:

| Tipus d'instància | Què és | Quan |
| --- | --- | --- |
| **Contenidor de sistema** | Una «màquina» amb `systemd`, serveis i usuaris, que **comparteix el nucli** de l'amfitrió | El cas habitual: servidors de laboratori lleugers i ràpids |
| **Contenidor d'aplicació (OCI)** | Una imatge d'OCI (estil Docker) executada per Incus | Reaprofitar imatges de Docker Hub puntualment |
| **Màquina virtual** | Una VM completa amb QEMU/KVM i el seu propi nucli | Quan cal un altre nucli, mòduls, o aïllament fort |

La diferència clau amb Docker: un contenidor de sistema d'Incus s'assembla a una màquina sencera (hi
entres, hi instal·les serveis, s'hi executa `systemd`), mentre que un contenidor de Docker està pensat
per a **un sol procés**. Per a un laboratori d'administració de sistemes, el model d'Incus encaixa millor.

## Origen i llicència

- Incus és un **fork de LXD**, creat el **2023** quan Canonical va moure LXD sota el seu paraigua. El
  manté la comunitat **Linux Containers** (la mateixa de LXC i LXCFS), amb Stéphane Graber al capdavant.
- Es publica sota llicència **Apache 2.0** (programari lliure), a diferència de Vagrant (BSL) o Docker
  Desktop. No hi ha cap restricció per fer-lo servir a l'aula o a l'empresa.
- Conviu amb LXD: qui vingui de LXD té una eina de migració. En aquesta guia fem servir sempre Incus.

## Versions i suport (LTS)

Incus publica una **versió LTS** cada dos anys i versions mensuals amb funcions noves entremig.

| Branca | Estat el desembre de 2026 | Suport |
| --- | --- | --- |
| **7.0 LTS** | LTS vigent (segona LTS del projecte) | Fins al **juny de 2031** |
| 6.0 LTS | LTS anterior | Només seguretat, uns 3 anys més |
| 7.x (mensuals) | Funcions noves (7.1, 7.2… i posteriors) | Fins a la mensual següent |

!!! note "Per a l'aula: tria LTS"
    Als laboratoris fem servir la branca **LTS** (7.0 a Ubuntu via Zabbly, o la que porti la distribució):
    rep correccions de seguretat durant anys i no canvia de comportament a mig curs. Les versions mensuals
    van bé per provar funcions noves, no per a un entorn docent estable.

Requisits mínims que va apujar la 7.0 LTS (respecte de la 6.0): **nucli Linux 6.12**, QEMU 8.2, LXC 6.0,
nftables 1.0 i dnsmasq 2.90. La 7.0 també va **eliminar el suport de cgroups v1** i del tallafocs antic
`xtables` (iptables/ip6tables/ebtables): ara el tallafocs es gestiona amb **nftables**. Ubuntu 26.04 i
AlmaLinux 10 compleixen de sobres aquests requisits.

## Contenidor sense privilegis: la idea central

Per defecte, els contenidors d'Incus són **sense privilegis**: funcionen dins d'un espai de noms d'usuari
on el **root de dins (UID 0) es correspon amb un UID normal i sense privilegis a l'amfitrió** (per exemple
el 1000000). Si un atacant aconsegueix ser root dins del contenidor, a l'amfitrió segueix sent un usuari
qualsevol. Ho veuràs demostrat al [Lab 4](laboratoris/lab04-privilegiat.md). Aquest és el motiu pel qual
Incus és una bona base per a un laboratori de ciberseguretat.

## Quan triar Incus, Vagrant, Docker o Proxmox

| Vols… | Eina | Per què |
| --- | --- | --- |
| Diverses «màquines» Linux lleugeres en un PC Linux | **Incus** | Contenidors de sistema: ràpids, barats, i amb VM quan calgui |
| Un laboratori sobre VirtualBox a Windows | **Vagrant** | Incus no funciona a Windows; Vagrant aixeca la VM Linux que l'allotja |
| Empaquetar i desplegar **una aplicació** i les seves dependències | **Docker** | Un procés per contenidor, imatges OCI, ecosistema de registres |
| Un **hipervisor de centre** amb VM i contenidors, web i clúster | **Proxmox VE** | Plataforma completa d'infraestructura; Incus hi pot conviure |

No són excloents: en aquesta guia Vagrant aixeca la VM que allotja Incus a l'aula, i a l'[annex B](annexos/proxmox.md)
Incus s'executa dins de Proxmox. La [guia de Docker del curs](https://diegogonzalez48.github.io/Docker-CE-Segur/)
cobreix el cas d'aplicacions.

## Autoavaluació

??? question "Quina diferència hi ha entre un contenidor de sistema d'Incus i un de Docker?"
    El d'Incus es comporta com una màquina completa: hi ha `systemd`, s'hi executen diversos serveis i
    usuaris, i t'hi connectes com a un servidor. El de Docker està pensat per a un sol procés o servei.
    Tots dos comparteixen el nucli de l'amfitrió.

??? question "Per què diem que Incus és «segur per defecte» en comparació amb un contenidor privilegiat?"
    Perquè els contenidors són sense privilegis: el root de dins es mapa a un usuari normal de
    l'amfitrió mitjançant un espai de noms d'usuari. Un escapament no et dona root a la màquina real.

??? question "Al laboratori, per què triem la branca LTS i no l'última versió mensual?"
    La LTS (7.0, amb suport fins al juny de 2031) rep correccions de seguretat durant anys i no canvia
    de comportament durant el curs. Les mensuals porten funcions noves però es mouen massa de pressa per
    a un entorn docent estable.

??? question "Tinc un PC amb Windows 11. Puc instal·lar Incus directament?"
    No: Incus necessita un amfitrió Linux. A l'aula es fa servir Vagrant per aixecar una VM Ubuntu i,
    a dins, Incus (annex A).

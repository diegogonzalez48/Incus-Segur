# Annex B · Incus a Proxmox i per a l'A7 de 0378

Incus i Proxmox VE resolen necessitats diferents però es poden combinar. Aquest annex explica com encaixa
Incus al laboratori del centre (el SuperMicro amb Proxmox VE) i com pot ser una alternativa lleugera per
al clúster d'alta disponibilitat de l'**A7 de 0378**.

## Incus com a alternativa lleugera al clúster de l'A7 de 0378

L'A7 de 0378 munta un **clúster Proxmox de 3 nodes niuats** per practicar alta disponibilitat. Això
demana molta RAM (tres VM de Proxmox dins de VirtualBox). Incus ofereix una alternativa molt més lleugera
per a part de l'exercici:

- **Clúster d'Incus**: tres contenidors de sistema (o tres VM lleugeres) units en un clúster d'Incus. Es
  practica el concepte de clúster, membres i on s'executa cada instància, amb una fracció dels recursos.
- Incus té funcions pròpies d'alta disponibilitat (grups de clúster, reubicació d'instàncies) que es
  poden explorar a escala d'aula.

!!! note "Què NO substitueix"
    El clúster d'Incus il·lustra el concepte de clúster i de reubicació, però **no** substitueix l'HA de
    màquines virtuals de Proxmox (migració en viu, tanca per quòrum). Per a l'A7 complet de 0378, el
    clúster Proxmox segueix sent la referència; Incus hi aporta una versió lleugera per entendre les idees
    amb pocs recursos.

## Incus dins de Proxmox VE

Al servidor del centre (SuperMicro amb Proxmox VE 9.3), pots executar Incus de dues maneres:

| On | Com | Quan |
| --- | --- | --- |
| Dins d'una **VM** de Proxmox | Una VM Ubuntu 26.04/AlmaLinux 10 amb Incus a dins | El més net: aïlla Incus del hipervisor; recomanat |
| Dins d'un **contenidor LXC** de Proxmox | Cal un LXC privilegiat i niuat (`nesting=1`) | Possible, però barreja dues capes de contenidors; evita-ho si pots |

L'opció recomanada és una **VM d'Incus a Proxmox**: Proxmox fa d'hipervisor del centre i, dins d'una VM,
Incus gestiona els contenidors del laboratori. Així cada capa fa la seva feina i no barreges el gestor de
contenidors amb l'hipervisor.

!!! tip "Proxmox per al centre, Incus per als laboratoris"
    Proxmox VE és la plataforma d'infraestructura del centre (VM, contenidors LXC, web, còpies). Incus és
    l'eina amb què els alumnes creen i destrueixen laboratoris de contenidors de manera ràpida i
    reproduïble, dins d'una VM. No competeixen: es complementen.

## Autoavaluació

??? question "Vols fer servir Incus al servidor Proxmox del centre. Dins d'una VM o d'un LXC?"
    Dins d'una **VM**: aïlla Incus de l'hipervisor i evita barrejar dues capes de contenidors. Fer-ho en
    un LXC exigiria un contenidor privilegiat i niuat, que complica la seguretat.

??? question "El clúster d'Incus substitueix l'HA de Proxmox de l'A7 de 0378?"
    No del tot: il·lustra el concepte de clúster i reubicació amb pocs recursos, però no reemplaça la
    migració en viu ni el quòrum de VM de Proxmox. És una versió lleugera per entendre les idees.

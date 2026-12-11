# 3 · Imatges

Una instància neix d'una **imatge**. Aquesta pàgina explica d'on surten les imatges, com verificar-les i
com muntar un servidor propi del centre quan no vols que cada alumne les baixi d'Internet.

## El servidor d'imatges per defecte: `images:`

El client d'Incus ve configurat amb el remot **`images:`**, que apunta a
[`images.linuxcontainers.org`](https://images.linuxcontainers.org). És un servidor **simplestreams**
(només fitxers estàtics sobre HTTPS) amb imatges de moltes distribucions.

```bash
incus remote list                       # remots configurats (hi ha images: i local:)
incus image list images: ubuntu/26.04   # filtra per distribució i versió
incus image list images: almalinux/10
```

Cada imatge té una **distribució**, una **versió**, una **variant** i un **tipus**:

| Element | Exemples | Què és |
| --- | --- | --- |
| Distribució/versió | `ubuntu/26.04`, `almalinux/10`, `kali/current` | Quin sistema |
| Variant | `default`, `cloud`, `desktop` | `cloud` porta **cloud-init** (la fem servir als perfils) |
| Tipus | contenidor, màquina virtual (`--vm`) | Segons com l'arrenquis |

```bash
incus launch images:ubuntu/26.04 c1              # contenidor, variant default
incus launch images:ubuntu/26.04/cloud web       # contenidor amb cloud-init
incus launch images:almalinux/10 alma --vm       # màquina virtual
```

!!! note "Variant `/cloud` per a cloud-init"
    Les variants acabades en `/cloud` porten `cloud-init` instal·lat. Són les que fan servir els perfils
    del [capítol 4](perfils-cloud-init.md) per configurar la màquina en crear-la. La variant `default`
    és més minsa i no té cloud-init.

!!! warning "Kali: contenidor sí, VM no"
    Al servidor `images:`, `kali/current` existeix com a **contenidor** (variants default i cloud), però
    **no com a màquina virtual**. Per al node atacant del [Lab 2](laboratoris/lab02-xarxa.md) fem servir
    el contenidor, que n'hi ha prou per a Nmap i les proves de xarxa.

## Verificar i gestionar imatges locals

Quan baixes una imatge, queda a la memòria cau local amb una **empremta** (SHA-256):

```bash
incus image list                  # imatges locals, amb àlies i empremta
incus image info images:ubuntu/26.04   # empremta, mida, data i propietats
incus image copy images:ubuntu/26.04 local: --alias ubuntu-base  # la desa localment amb un àlies
incus image delete ubuntu-base
```

L'empremta és el que permet comprovar que dues còpies són idèntiques: la de l'amfitrió i la del servidor
del centre han de coincidir.

## Un servidor d'imatges propi del centre

Baixar les imatges d'Internet a cada PC és lent i depèn de la xarxa. El millor és un **servidor
simplestreams propi** (`imatges.empresa.lab`): són fitxers estàtics servits per HTTPS amb un certificat
vàlid (per exemple, amb la CA interna del curs i Nginx). L'eina `incus-simplestreams` manté l'arbre.

```bash title="exemples/imatges/servidor-simplestreams.sh"
--8<-- "exemples/imatges/servidor-simplestreams.sh"
```

El client s'hi connecta així (l'URL ha de ser **HTTPS**):

```bash
incus remote add centre https://imatges.empresa.lab --protocol=simplestreams
incus image list centre:
incus launch centre:ubuntu/26.04 c1
```

!!! tip "HTTPS obligatori i certificat vàlid"
    Un remot simplestreams **ha de** ser HTTPS i, per defecte, amb un certificat de confiança. Fes servir
    la CA interna del curs (step-ca o easy-rsa) perquè els PC de l'aula el validin sense avisos.

## Alternativa sense servidor: exportar i importar

Si no hi ha servidor (o no hi ha xarxa), pots **exportar** una imatge a fitxers, copiar-los per USB o una
carpeta compartida i **importar-los** a l'altra màquina, verificant-ne sempre el SHA-256:

```bash title="exemples/imatges/exporta-importa.sh"
--8<-- "exemples/imatges/exporta-importa.sh"
```

## OCI: imatges d'aplicació (Docker Hub)

Incus també pot executar imatges **OCI** (estil Docker). És útil per reaprofitar una imatge puntual,
però recorda que una imatge OCI està pensada per a **un procés**, no per administrar-la com una màquina.

```bash
incus remote add docker https://docker.io --protocol=oci
incus launch docker:nginx:stable nginx-oci
```

Per treballar de debò amb contenidors d'aplicació, consulta la
[guia de Docker del curs](https://diegogonzalez48.github.io/Docker-CE-Segur/).

## Autoavaluació

??? question "Què és un servidor simplestreams i per què no li cal cap programa especial?"
    És un servidor d'imatges fet només de **fitxers estàtics** (índexs i imatges) servits per HTTPS.
    Com que són fitxers estàtics, n'hi ha prou amb un servidor web normal (Nginx, Apache); no cal cap
    dimoni d'Incus.

??? question "Per què fem servir la variant `/cloud` als perfils?"
    Perquè porta `cloud-init`, que permet configurar la màquina (paquets, fitxers, ordres) en el primer
    arrencada a partir de les dades que li passem des del perfil. La variant `default` no en té.

??? question "Com comproves que la imatge del servidor del centre és la mateixa que esperaves?"
    Per l'empremta SHA-256: `incus image info` la mostra, i en exportar/importar es verifica amb
    `sha256sum --check`. Si l'empremta coincideix, el contingut és idèntic.

??? question "Puc crear una màquina virtual de Kali des de `images:`?"
    No: `kali/current` només hi és com a contenidor. Per a les proves de xarxa del curs n'hi ha prou amb
    el contenidor; si necessitessis una VM de Kali, hauries de generar-la a part.

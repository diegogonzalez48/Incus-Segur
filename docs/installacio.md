# 1 · Instal·lació segura

Incus necessita un amfitrió **Linux**. Aquesta pàgina cobreix les dues vies natives (Ubuntu 26.04 i
AlmaLinux 10). Si el teu amfitrió és Windows, aixeca primer una VM Ubuntu amb Vagrant
([annex A](annexos/vagrant.md)) i després segueix la via d'Ubuntu aquí dins.

!!! info "Instal·lació guiada"
    Tot el que hi ha en aquesta pàgina està automatitzat, de manera idempotent i verificant la clau del
    repositori, al guió [`exemples/installacio/instal-incus.sh`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/installacio).
    La pàgina explica què fa cada pas perquè el puguis fer a mà i entendre'l.

## Ubuntu 26.04: paquet de la distribució o Zabbly

A Ubuntu 26.04 hi ha **dues fonts** d'Incus. Tria segons el que necessitis:

| Font | Versió | Interfície web | Quan |
| --- | --- | --- | --- |
| Paquet d'Ubuntu (`universe`) | branca **6.0 LTS** | no | Simplicitat, calendari d'actualitzacions d'Ubuntu |
| Repositori **Zabbly** (`lts-7.0`) | branca **7.0 LTS** | sí (`incus-ui-canonical`) | Última LTS, funcions i pedaços més recents |

Zabbly és el repositori oficial de paquets que manté Stéphane Graber (el responsable d'Incus) i que
cobreix Ubuntu 22.04, 24.04 i 26.04. En aquesta guia fem servir **Zabbly lts-7.0**.

=== "Ubuntu + Zabbly (7.0 LTS, recomanat)"

    ```bash
    # 1. Clau del repositori, verificant-ne l'empremta abans de confiar-hi.
    sudo install -d -m 0755 /etc/apt/keyrings
    clau=$(mktemp)
    curl -fsSL https://pkgs.zabbly.com/key.asc -o "$clau"
    gpg --show-keys --with-colons "$clau" | awk -F: '$1=="fpr"{print $10}'
    # Ha de coincidir amb: 4EFC590696CB15B87C73A3AD82CC8797C838DCFD
    sudo install -m 0644 "$clau" /etc/apt/keyrings/zabbly.asc && rm "$clau"

    # 2. Repositori (format deb822). VERSION_CODENAME = resolute a Ubuntu 26.04.
    . /etc/os-release
    sudo tee /etc/apt/sources.list.d/zabbly-incus-lts-7.0.sources > /dev/null <<EOF
    Enabled: yes
    Types: deb
    URIs: https://pkgs.zabbly.com/incus/lts-7.0
    Suites: ${VERSION_CODENAME}
    Components: main
    Architectures: $(dpkg --print-architecture)
    Signed-By: /etc/apt/keyrings/zabbly.asc
    EOF

    # 3. Instal·la, comprovant primer d'on sortirà el paquet.
    sudo apt-get update
    apt-cache policy incus          # ha de dir pkgs.zabbly.com
    sudo apt-get install incus
    ```

=== "Ubuntu, paquet de la distribució (6.0 LTS)"

    ```bash
    sudo apt-get update
    sudo apt-get install incus      # branca 6.0 LTS, sense interfície web
    ```

!!! warning "No barregis les dues fonts alhora"
    Si poses el repositori de Zabbly, comprova amb `apt-cache policy incus` que l'origen triat és el que
    vols **abans** d'instal·lar. Tenir dos orígens per al mateix paquet porta a actualitzacions confuses.

## AlmaLinux 10

A AlmaLinux 10, Incus **encara no és a l'EPEL** (situació a finals de 2026). La via pràctica és el
repositori **COPR `neelc/incus`** de la comunitat, que compila Incus per a EL10; l'EPEL només aporta
dependències. No és un projecte oficial d'Incus ni d'AlmaLinux: revisa'n la procedència abans de confiar-hi.

```bash
# EPEL (dependències) i el COPR de la comunitat (Incus).
sudo dnf -y install epel-release
cd /etc/yum.repos.d
sudo curl -fsSLO https://copr.fedorainfracloud.org/coprs/neelc/incus/repo/rhel+epel-10/neelc-incus-rhel+epel-10.repo

# Incus, el client i (opcional) el mòdul de política SELinux i QEMU per a VM.
sudo dnf install incus incus-tools

# Rangs d'UID/GID per als contenidors sense privilegis (el paquet no els crea).
echo "root:1000000:1000000000" | sudo tee -a /etc/subuid /etc/subgid

sudo systemctl enable --now incus.service
```

!!! note "Verifica les dades a les fonts oficials"
    Els noms de paquets, el COPR i les versions canvien. Abans de fer-ho servir en producció, contrasta
    amb la [documentació d'instal·lació d'Incus](https://linuxcontainers.org/incus/docs/main/installing/)
    i amb el COPR. Aquesta guia descriu la situació de finals de 2026.

## Posar l'usuari al grup `incus-admin`

Per fer servir Incus sense `sudo`, el teu usuari ha de ser al grup **`incus-admin`**:

```bash
sudo usermod -aG incus-admin "$USER"
newgrp incus-admin        # o torna a iniciar sessió
```

!!! danger "incus-admin equival a root"
    Qui és al grup `incus-admin` controla el dimoni d'Incus del tot i, per tant, **pot obtenir el control
    de l'amfitrió** (per exemple, amb un contenidor privilegiat que munti el disc de l'amfitrió, com es
    veu al [Lab 4](laboratoris/lab04-privilegiat.md)). Dona aquest accés només a qui confiaries el root
    de la màquina.

## `incus admin init`, opció per opció

La primera vegada, cal inicialitzar Incus. La forma interactiva és `incus admin init`; les respostes
importants són:

| Pregunta | Què decideix | Recomanació al laboratori |
| --- | --- | --- |
| *Clustering* | Unir-se a un clúster d'Incus | **no** (una sola màquina) |
| *Storage pool* i controlador | On es desen instàncies i imatges | **btrfs** o **zfs** (permeten instantànies i quotes de disc); **dir** si el nucli no en té |
| Mida del *pool* | Espai reservat en un fitxer | 20–30 GiB per al laboratori |
| *Network bridge* | Pont gestionat amb DHCP i NAT | **sí**, p. ex. `incusbr0` 10.200.0.1/24 |
| *IPv6* | Adreçament IPv6 al pont | **none** al laboratori (simplifica) |
| *Remote access* (`core.https_address`) | Obrir l'API per xarxa | **no**: només el sòcol local (vegeu [seguretat](seguretat.md)) |
| *Automatic image update* | Baixar actualitzacions de les imatges | sí |

Per a l'aula és millor fer-ho de manera **reproduïble** amb un fitxer de preconfiguració, que és el que
fa servir el guió i també el laboratori amb Vagrant:

```yaml title="exemples/installacio/preseed.yaml"
--8<-- "exemples/installacio/preseed.yaml"
```

```bash
sudo incus admin init --preseed < exemples/installacio/preseed.yaml
# Per veure en aquest mateix format la configuració que tens ara:
incus admin init --dump
```

El guió complet, amb verificació de la clau i adaptació a Ubuntu/AlmaLinux:

```bash title="exemples/installacio/instal-incus.sh"
--8<-- "exemples/installacio/instal-incus.sh"
```

## Comprovació

```bash
incus version          # client i servidor; al laboratori, el servidor hauria de ser 7.0.x (Zabbly) o 6.0.x
incus list             # buit, però sense errors
incus network list     # hi ha d'haver incusbr0
incus storage list     # hi ha d'haver el pool default
```

!!! tip "firewalld a AlmaLinux"
    Si l'amfitrió té `firewalld` actiu (habitual a AlmaLinux), afegeix el pont a la zona de confiança o
    el DHCP i el DNS dels contenidors no funcionaran:
    `sudo firewall-cmd --permanent --zone=trusted --add-interface=incusbr0 && sudo firewall-cmd --reload`.

## Autoavaluació

??? question "Per què verifiquem l'empremta de la clau de Zabbly abans d'afegir el repositori?"
    Perquè tot el que instal·lem d'aquell repositori anirà signat amb aquella clau. Si acceptéssim una
    clau qualsevol, un atacant que suplantés el servidor ens podria colar paquets maliciosos. L'empremta
    la contrastem amb la publicada al projecte.

??? question "Quina diferència hi ha, a Ubuntu 26.04, entre el paquet de la distribució i el de Zabbly?"
    El de la distribució és la branca 6.0 LTS i no porta interfície web; el de Zabbly `lts-7.0` és la
    branca 7.0 LTS, amb funcions i pedaços més recents i la interfície web opcional.

??? question "Per què triem btrfs o zfs com a controlador d'emmagatzematge i no dir?"
    Perquè permeten instantànies instantànies i quotes de disc per instància (`size`), que farem servir
    als laboratoris. `dir` funciona a tot arreu però no ofereix aquestes funcions.

??? question "Què vol dir que «incus-admin equival a root»?"
    Que qualsevol membre d'aquest grup pot fer que Incus executi accions amb privilegis a l'amfitrió
    (per exemple, muntar-ne el disc en un contenidor privilegiat). Per tant, equival a donar accés de
    root a la màquina.

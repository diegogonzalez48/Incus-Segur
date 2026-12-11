# Lab 4 · Privilegiat vs no privilegiat

| Camp | Valor |
| --- | --- |
| **Objectiu** | Demostrar de manera controlada per què un contenidor **privilegiat** pot comprometre l'amfitrió i un de **sense privilegis** no |
| **Màquines** | `noprivi` (per defecte) i `privi` (`security.privileged=true`), Ubuntu 26.04 |
| **Eines** | Incus, mapes d'UID (espai de noms d'usuari), un dispositiu `disk` |
| **Carpeta** | [`exemples/lab04-privilegiat`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/lab04-privilegiat) |
| **RAM / disc** | ~0,5 GB / ~1 GB · **Durada** 2 h |

!!! danger "Avís ètic i de seguretat — llegeix-ho abans de començar"
    Aquest laboratori crea **a propòsit** un binari *setuid* de root a l'amfitrió i munta el disc de
    l'amfitrió dins d'un contenidor, per demostrar el perill d'un contenidor privilegiat. Executa'l
    **només dins de la VM de laboratori** (`incus01`), que pots esborrar amb `vagrant destroy`. Mai en
    un servidor real ni al teu ordinador. El guió té un fre: només s'executa si l'amfitrió es diu
    `incus01` o si hi poses `LAB4_ACCEPTO=si`.

## Idea

Un contenidor **sense privilegis** s'executa dins d'un espai de noms d'usuari: el root de dins (UID 0)
es mapa a un UID normal de l'amfitrió. Un **privilegiat** no fa aquest mapatge: el seu root és el root de
l'amfitrió. Ho veurem amb un experiment que es pot repetir i raonar.

```text
 noprivi (sense privilegis)   root de dins → UID 1000000 de l'amfitrió  → no pot
 privi   (privilegiat)        root de dins → UID 0 (root) de l'amfitrió → pot comprometre'l
```

## 1. Preparar

```bash
cd exemples/lab04-privilegiat
sudo ./demo.sh prepara     # crea /srv/lab4 a l'amfitrió i els contenidors noprivi i privi
```

Tots dos contenidors munten la mateixa carpeta de l'amfitrió (`/srv/lab4`, propietat de root) a
`/mnt/amfitrio`.

```bash title="exemples/lab04-privilegiat/demo.sh"
--8<-- "exemples/lab04-privilegiat/demo.sh"
```

## 2. Comparar els mapes d'UID

```bash
sudo ./demo.sh compara
```

La diferència es veu al `uid_map` i en com l'amfitrió veu el procés `init` de cada contenidor. Aquests
són els valors **reals** obtinguts en provar-ho:

```text
noprivi  /proc/self/uid_map →   0   1000000   1000000000   (UID 0 de dins = 1000000 a l'amfitrió)
privi    /proc/self/uid_map →   0         0   4294967295   (UID 0 de dins = 0, root de l'amfitrió)

init de noprivi vist des de l'amfitrió →  usuari 1000000
init de privi   vist des de l'amfitrió →  usuari root
```

Ja aquí es veu tot: el root de `noprivi` és l'usuari 1000000 de l'amfitrió; el de `privi` és root de debò.

## 3. L'intent d'escapament

```bash
sudo ./demo.sh escapa      # cada contenidor copia bash a /mnt/amfitrio i hi posa el bit setuid de root
./demo.sh prova            # (com a usuari normal de l'amfitrió) executa els binaris deixats
```

Què passa:

- **`noprivi`**: el fitxer que deixa a l'amfitrió queda propietat de l'UID 1000000, **no** de root. El
  bit setuid, si s'aplica, és d'aquell usuari sense privilegis: executar-lo **no dona root**.
- **`privi`**: el fitxer queda propietat de **root** amb el bit setuid. Qualsevol usuari de l'amfitrió
  que l'executi obté un intèrpret amb privilegis de root. El contenidor ha compromès l'amfitrió.

## 4. Per què «incus-admin = root»

```bash
sudo ./demo.sh arrel       # munta / de l'amfitrió dins de privi i llegeix /etc/shadow
```

Afegir un dispositiu `disk` amb `source=/` és una acció que pot fer **qualsevol membre d'incus-admin**,
sense `sudo`. En un contenidor privilegiat, això permet llegir i escriure tot el disc de l'amfitrió
(inclòs `/etc/shadow`). Per això ser a `incus-admin` equival a tenir root a la màquina, i per això els
alumnes se separen amb **projectes**, no afegint-los a aquest grup.

## 5. Neteja

```bash
sudo ./demo.sh neteja
```

!!! note "Què hem provat de debò i què no"
    En preparar aquesta guia s'ha verificat de debò la part central —els mapes d'UID de `noprivi` i
    `privi` (els valors de dalt són reals)—. Les fases `escapa`, `prova` i `arrel` creen un binari setuid
    de root i munten el disc de l'amfitrió: **només s'han validat sintàcticament** i s'han de fer a la VM
    de laboratori d'un sol ús, mai en una màquina real. El fre del guió (`incus01` o `LAB4_ACCEPTO=si`) hi
    és justament per evitar execucions accidentals.

## Llista de comprovació

- [ ] He vist que el `uid_map` de `noprivi` mapa el 0 a 1000000 i el de `privi` el mapa al 0.
- [ ] A l'amfitrió, l'`init` de `noprivi` és d'un usuari sense privilegis i el de `privi` és root.
- [ ] El binari que deixa `noprivi` **no** dona root; el de `privi` **sí**.
- [ ] Entenc per què `incus-admin` equival a root (el munt de `/` en un contenidor privilegiat).
- [ ] He esborrat tot el laboratori i sé que només s'ha de fer en una VM d'un sol ús.

## Reptes

1. Afegeix `security.idmap.isolated=true` a dos contenidors sense privilegis i comprova amb `uid_map`
   que **no** comparteixen el mateix rang d'UID. Per què és important entre alumnes?
2. Fes servir una **VM** (`--vm`) en lloc d'un contenidor privilegiat per a una tasca que necessiti root
   de debò, i raona per què és la manera segura de fer-ho.
3. Investiga `raw.idmap` per mapar un usuari concret de l'amfitrió dins d'un contenidor sense privilegis
   (per compartir fitxers) sense fer-lo privilegiat.
4. Documenta l'incident com si fossis l'equip blau de C038: quina evidència deixaria a l'amfitrió un
   contenidor privilegiat que ha deixat un binari setuid?

## Autoavaluació

??? question "Què mostra el `uid_map` d'un contenidor sense privilegis i què vol dir?"
    Una línia com `0 1000000 1000000000`: l'UID 0 (root) de dins es correspon amb l'UID 1000000 de
    l'amfitrió, i a partir d'aquí 1000000000 UID. Vol dir que el root de dins és, a fora, un usuari
    normal i sense privilegis.

??? question "Per què el binari setuid que deixa `noprivi` no dona root a l'amfitrió?"
    Perquè el fitxer queda propietat de l'UID 1000000 (no de root), ja que tot el que escriu el
    contenidor passa pel mapatge. El bit setuid d'un usuari sense privilegis no atorga cap privilegi.

??? question "Com pot un contenidor privilegiat llegir `/etc/shadow` de l'amfitrió?"
    Muntant el disc de l'amfitrió (`disk` amb `source=/`) dins del contenidor. Com que el seu root és el
    root de l'amfitrió, hi té accés complet. Qui pugui afegir aquest dispositiu (incus-admin) té, de fet,
    root a la màquina.

??? question "Necessites root de debò per a una tasca. Com ho fas de manera segura?"
    Amb una **màquina virtual** (`--vm`), que té el seu propi nucli i no comparteix el de l'amfitrió, en
    lloc d'un contenidor privilegiat. Així el root de la tasca no és el root de la màquina real.

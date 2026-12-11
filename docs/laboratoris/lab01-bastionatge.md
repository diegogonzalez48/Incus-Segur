# Lab 1 · Bastionatge amb Ansible (Ubuntu i AlmaLinux)

| Camp | Valor |
| --- | --- |
| **Objectiu** | Mesurar la seguretat de dos contenidors recent creats (Ubuntu 26.04 i AlmaLinux 10), aplicar-hi bastionatge amb **Ansible** des de la màquina amfitriona i demostrar la millora amb Lynis/OpenSCAP |
| **Màquines** | `lab1-ubu01` (Ubuntu 26.04) i `lab1-alma01` (AlmaLinux 10), ~256 MB cadascun |
| **Eines** | Incus, Ansible (connector `community.general.incus`), Lynis, OpenSCAP, fail2ban, auditd |
| **Carpeta** | [`exemples/lab01-bastionatge`](https://github.com/diegogonzalez48/Incus-Segur/tree/main/exemples/lab01-bastionatge) |
| **RAM / disc** | ~0,5 GB / ~1 GB · **Durada** 2 h |

## Idea

Ansible configura els contenidors **des de la VM amfitriona**, sense SSH ni claus: el connector
`community.general.incus` fa servir `incus exec` per darrere. Així practiques la mateixa eina que faràs
servir amb servidors reals, però contra contenidors que pots crear i esborrar en segons.

```text
 incus launch ──► Lynis (abans) ──► ansible-playbook bastionat.yml ──► comprova.sh + Lynis (després)
 (ubu01 i alma01)                   (connector incus, des de l'amfitrió)
```

## 1. Crear els contenidors i la línia de base

```bash
cd exemples/lab01-bastionatge
./lab1.sh up        # crea ubu01 i (si hi ha imatge) alma01, i mostra l'índex de Lynis ABANS
```

L'orquestrador:

```bash title="exemples/lab01-bastionatge/lab1.sh"
--8<-- "exemples/lab01-bastionatge/lab1.sh"
```

L'inventari fa servir el connector d'Incus, de manera que Ansible no necessita xarxa ni claus cap als
contenidors:

```yaml title="exemples/lab01-bastionatge/inventari.yml"
--8<-- "exemples/lab01-bastionatge/inventari.yml"
```

## 2. Aplicar el bastionatge amb Ansible

```bash
./lab1.sh bastiona      # ansible-playbook -i inventari.yml bastionat.yml
```

El playbook detecta la família del sistema (Debian o RedHat) i aplica, a tots dos, SSH només amb clau,
fail2ban i regles d'auditoria. És **idempotent**: una segona passada no canvia res (`changed=0`).

```yaml title="exemples/lab01-bastionatge/bastionat.yml"
--8<-- "exemples/lab01-bastionatge/bastionat.yml"
```

!!! note "El `01-` del fitxer d'SSH no és casual"
    A `sshd_config`, **el primer valor que es llegeix és el que val**, i els fitxers de `sshd_config.d/`
    es llegeixen per ordre alfabètic. Si el nostre es digués `99-`, un `50-cloud-init.conf` amb
    `PasswordAuthentication yes` el guanyaria. La tasca d'Ansible **valida** la configuració amb `sshd -t`
    abans de desar-la: si hi ha un error, no s'aplica i no perds l'accés.

## 3. Comprovar i tornar a auditar

```bash
./lab1.sh comprova      # torna a passar Lynis i comprova SSH i fail2ban a cada contenidor
```

La comprovació llegeix la configuració **efectiva** d'SSH (`sshd -T`), no el que posa al fitxer:

```bash title="exemples/lab01-bastionatge/comprova.sh"
--8<-- "exemples/lab01-bastionatge/comprova.sh"
```

## 4. Què té sentit dins d'un contenidor i què no

Aquesta és la lliçó de seguretat del laboratori. No tot el bastionatge d'una màquina física té sentit
dins d'un contenidor de sistema:

| Mesura | Dins d'un contenidor? | Per què |
| --- | --- | --- |
| SSH només amb clau, fail2ban | **Sí** | El servei és del contenidor |
| Regles de `sysctl` de xarxa pròpies | Sí (espai de noms propi) | No afecta l'amfitrió |
| **auditd** (auditoria del nucli) | **No / parcial** | El subsistema d'auditoria del nucli és **de l'amfitrió**; dins del contenidor sovint no arrenca |
| Tallafocs del nucli per a tota la màquina | De l'amfitrió | El nucli és compartit |
| Carregar mòduls del nucli | De l'amfitrió | Un contenidor sense privilegis no pot |
| Xifratge de disc | De l'amfitrió | El disc és de l'amfitrió |

!!! warning "auditd dins del contenidor"
    Quan `bastionat.sh` (o el playbook) intenta arrencar `auditd` dins del contenidor, pot fallar: el
    registre d'auditoria del nucli el controla **l'amfitrió**. És un bon moment per parlar de la frontera
    entre el que és responsabilitat del contenidor i el que ho és de l'amfitrió. L'auditoria real del
    nucli es configura a l'amfitrió (o, al laboratori amb Vagrant, a la VM amfitriona).

## 5. OpenSCAP a AlmaLinux

A l'AlmaLinux, a més de Lynis, pots passar un perfil CIS amb OpenSCAP:

```bash
incus exec lab1-alma01 -- dnf -y install openscap-scanner scap-security-guide
incus exec lab1-alma01 -- oscap xccdf eval \
  --profile cis_server_l1 --report /root/informe-cis.html \
  /usr/share/xml/scap/ssg/content/ssg-almalinux10-ds.xml || true
incus file pull lab1-alma01/root/informe-cis.html ./informe-cis.html
```

## Registre de bastionatge

Documenta cada mesura amb el mateix format que a C037:

| Mesura | Amenaça | Referència | Canvi | Comprovació | Reversió |
| --- | --- | --- | --- | --- | --- |
| SSH només amb clau | Força bruta i robatori de contrasenyes | CIS 5.1.x | `01-bastionat.conf` | `sshd -T ⎮ grep passwordauthentication` | Esborrar el fitxer i reiniciar ssh |
| fail2ban a SSH | Força bruta distribuïda | CIS | `jail.d/sshd.local` | `fail2ban-client status sshd` | Desactivar el jail |
| Auditoria d'identitat | Modificació no detectada de comptes | CIS 4.1.x | `identitat.rules` | `ausearch -k identitat` (a l'amfitrió) | Esborrar les regles |

## Llista de comprovació

- [ ] He apuntat l'índex de Lynis **abans** i **després** a cada contenidor.
- [ ] `./lab1.sh bastiona` dona `failed=0`, i una segona passada dona `changed=0` (és idempotent).
- [ ] `comprova.sh` dona totes les comprovacions en `[OK]`.
- [ ] He vist que `auditd` no arrenca dins del contenidor i sé explicar per què.
- [ ] (AlmaLinux) He generat l'informe CIS amb OpenSCAP.
- [ ] He omplert el registre de bastionatge amb totes les mesures.

## Reptes

1. Afegeix al playbook tres recomanacions de Lynis (secció *Suggestions*) i torna a mesurar l'índex.
2. Fes que el playbook configuri també un usuari sense privilegis amb la seva clau pública, i prova
   l'accés per SSH *de debò* cap a la IP del contenidor (canviant el connector a `ssh` a l'inventari).
3. Afegeix una regla d'auditoria per a `/usr/bin/sudo` i comprova, **a l'amfitrió**, que l'execució de
   `sudo` dins del contenidor hi queda registrada.
4. Compara l'índex de Lynis d'un contenidor amb el d'una VM (`--vm`) acabada de crear. Explica les
   diferències.

## Autoavaluació

??? question "Per què Ansible no necessita SSH ni claus per configurar els contenidors?"
    Perquè l'inventari fa servir el connector `community.general.incus`, que executa les tasques amb
    `incus exec` per darrere. És el mateix camí que faries servir a mà amb `incus exec`.

??? question "La tasca d'SSH valida amb `sshd -t` abans de desar. Què evitem?"
    Que una configuració amb un error deixi el servei sense arrencar i, en un servidor real, et quedis
    sense accés. Si la validació falla, el fitxer no s'aplica.

??? question "Per què `auditd` pot no arrencar dins del contenidor?"
    Perquè el subsistema d'auditoria del nucli és únic i el controla l'amfitrió. Dins d'un contenidor
    sense privilegis no s'hi pot connectar. L'auditoria real del nucli es fa a l'amfitrió.

??? question "Què vol dir que el playbook és idempotent i com ho comproves?"
    Que aplicar-lo dues vegades deixa el sistema igual: la segona execució no fa canvis. Es comprova
    mirant que el `PLAY RECAP` de la segona passada dona `changed=0`.

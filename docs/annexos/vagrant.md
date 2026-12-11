# Annex A · Incus amb Vagrant (PC de l'aula)

Els PC de l'aula tenen **Windows 11 amb VirtualBox** i Incus només funciona en amfitrions Linux. La via
principal per a l'alumnat és **Vagrant + Incus**: Vagrant aixeca una VM Ubuntu 26.04 i, a dins, Incus
crea els nodes dels laboratoris. Aquest annex reaprofita les convencions de la guia
[Vagrant-Segur](https://diegogonzalez48.github.io/Vagrant-Segur/).

```text
 Windows 11 ─► VirtualBox ─► VM Ubuntu 26.04 (incus01) ─► Incus ─► contenidors dels laboratoris
                             (Vagrant)                     (nativa)
```

## El Vagrantfile

Reaprofita les convencions de Vagrant-Segur: `BOX_REPO`, `ignore_box_vagrantfile`, carpeta sincronitzada
desactivada, porta-retalls desactivat i `host_ip` 127.0.0.1 per als ports. Instal·la Incus amb el guió de
la [instal·lació](../installacio.md) i hi copia els exemples (sense carpeta compartida: una còpia d'un sol
sentit).

```ruby title="exemples/vagrant-incus/Vagrantfile"
--8<-- "exemples/vagrant-incus/Vagrantfile"
```

```bash
cd exemples/vagrant-incus
vagrant up                 # crea la VM, instal·la Incus i hi copia els exemples
vagrant ssh                # entra a la VM; a dins: incus list
```

## Recursos i virtualització niuada

| Variable | Per defecte | Què fa |
| --- | --- | --- |
| `INCUS_RAM` | 4096 | MB de RAM de la VM (6144 si faràs servir VM d'Incus) |
| `INCUS_CPUS` | 2 | Nuclis de la VM |
| `INCUS_VM=1` | desactivat | Activa la **virtualització niuada** per crear VM d'Incus a dins |
| `INCUS_ORIGEN` | zabbly | `distro` per fer servir el paquet d'Ubuntu (6.0 LTS) |
| `BOX_REPO` | — | Repositori de boxes del centre (vegeu Vagrant-Segur) |

!!! warning "VM d'Incus dins de Vagrant: virtualització niuada"
    Els **contenidors** d'Incus funcionen dins de la VM de Vagrant sense res especial. Però per crear
    **màquines virtuals** amb Incus (`--vm`) cal que la VM tingui virtualització per maquinari: activa-la
    amb `INCUS_VM=1` (el Vagrantfile posa `--nested-hw-virt on`). A VirtualBox, la virtualització niuada
    depèn de la CPU de l'amfitrió i no sempre és fiable; si falla, fes servir contenidors, que n'hi ha
    prou per a gairebé tots els laboratoris d'aquesta guia.

## Memòria per laboratori dins de la VM

Amb 4 GB a la VM n'hi ha prou per als laboratoris basats en contenidors (Lab 1, 2, 3 i 4). Si en algun
repte vols crear una VM d'Incus, puja la VM de Vagrant a 6 GB (`INCUS_RAM=6144`) i activa `INCUS_VM=1`.

## Autoavaluació

??? question "Per què no instal·lem Incus directament a Windows?"
    Perquè Incus necessita un amfitrió Linux (fa servir espais de noms i cgroups del nucli de Linux). A
    Windows, Vagrant aixeca una VM Ubuntu que fa d'amfitrió d'Incus.

??? question "Els contenidors funcionen dins de la VM de Vagrant, però les VM d'Incus no. Què et falta?"
    La virtualització niuada: la VM de Vagrant necessita VT-x/AMD-V exposat a dins per executar QEMU/KVM.
    S'activa amb `INCUS_VM=1` (`--nested-hw-virt on`), i depèn que la CPU i VirtualBox ho permetin.

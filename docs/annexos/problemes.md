# Annex E · Resolució de problemes

!!! tip "Primer pas sempre"
    Mira el registre de la instància amb `incus info --show-log <nom>` i els esdeveniments del dimoni amb
    `incus monitor`. Per a la xarxa, `incus network list` i `nft list ruleset` a l'amfitrió.

| Símptoma | Causa probable | Solució |
| --- | --- | --- |
| `incus: command not found` després d'instal·lar | El teu usuari no té la ruta o la sessió no s'ha refrescat | Torna a iniciar sessió; comprova amb `which incus` |
| `Permission denied` en fer `incus list` sense sudo | No ets al grup `incus-admin` | `sudo usermod -aG incus-admin $USER` i `newgrp incus-admin` |
| Un contenidor no té IPv4 | El pont no té DHCP o firewalld el bloqueja | Comprova `incus network show incusbr0`; a AlmaLinux, afegeix el pont a la zona `trusted` de firewalld |
| `Failed to get image` del servidor `images:` | Sense sortida a Internet o DNS | Comprova la xarxa de l'amfitrió; fes servir el servidor del centre o `export/import` |
| La variant sense `/cloud` no aplica `cloud-init.*` | La imatge no porta cloud-init | Fes servir la variant `/cloud` (p. ex. `images:ubuntu/26.04/cloud`) |
| `cloud-init status` diu `error` | Un mòdul ha fallat (xarxa, paquets) | `incus exec c -- cloud-init status --long` per veure quin mòdul i per què |
| La VM d'Incus no arrenca: `KVM support is missing` | No hi ha `/dev/kvm` (sense virtualització niuada) | A Vagrant, `INCUS_VM=1`; comprova VT-x/AMD-V a la UEFI i la niuada a VirtualBox |
| `auditd` no arrenca dins del contenidor | L'auditoria del nucli és de l'amfitrió | És esperat; configura auditd a l'amfitrió (vegeu el Lab 1) |
| nftables dins del contenidor: `log` no apareix | El registre del nucli és de l'amfitrió | Mira `journalctl -k` a l'amfitrió (vegeu el Lab 2) |
| Una ACL sembla bloquejar DHCP o DNS | Els serveis de base s'avaluen abans que les ACL, però pots haver bloquejat la sortida | Revisa les regles; els serveis del propi Incus no es poden bloquejar amb ACL, però la teva regla `egress reject` sí que afecta la resta |
| Dos contenidors al mateix pont es veuen malgrat l'ACL | En ponts, les ACL no filtren entre instàncies del mateix pont | Fes servir `security.port_isolation` o el filtratge al NIC |
| `incus delete` falla: la instància està en marxa | Cal aturar-la primer | `incus delete <nom> --force` |
| La quota de disc (`size`) sembla ignorada | El pool fa servir el controlador `dir` | Fes servir un pool `btrfs`/`zfs`/`lvm`; `dir` no aplica quotes de disc |
| Virtualització niuada inestable a VirtualBox | Depèn de la CPU i de la versió de VirtualBox | Fes servir contenidors en lloc de VM d'Incus; n'hi ha prou per a gairebé tot |
| `Error: This kernel does not support cgroup v1` o similars | Incus 7.0 ha retirat cgroup v1 i xtables | Fes servir un nucli amb cgroup v2 (Ubuntu 26.04 i AlmaLinux 10 ja el porten) |

## Reiniciar de zero un laboratori

Cada laboratori té el seu `down` (o `neteja`). Per començar net:

```bash
./lab2.sh down        # esborra nodes, perfils, ACL i xarxes del Lab 2
./lab2.sh up          # i torna a aixecar-lo
```

Com que és idempotent, també pots tornar a executar `up` sobre un laboratori a mig fer.

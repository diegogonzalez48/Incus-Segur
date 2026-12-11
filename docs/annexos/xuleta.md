# Annex D · Xuleta d'ordres

Resum de les ordres més útils d'Incus. Hi ha més detall a cada capítol.

## Instàncies

| Ordre | Què fa |
| --- | --- |
| `incus launch images:ubuntu/26.04 c1` | Crea i engega un contenidor |
| `incus launch images:ubuntu/26.04 vm1 --vm` | Crea i engega una màquina virtual |
| `incus init images:ubuntu/26.04 c1` | Crea sense engegar |
| `incus start/stop/restart c1` | Engega / atura / reinicia |
| `incus delete c1 [--force]` | Esborra (amb `--force` encara que estigui engegada) |
| `incus list` · `incus info c1` | Llista · detall |
| `incus exec c1 -- <ordre>` · `incus shell c1` | Executa una ordre · intèrpret interactiu |

## Fitxers i instantànies

| Ordre | Què fa |
| --- | --- |
| `incus file push local c1/ruta` | Copia cap a dins |
| `incus file pull c1/ruta local` | Copia cap a fora |
| `incus snapshot create c1 nom` | Instantània |
| `incus snapshot restore c1 nom` | Restaura |
| `incus snapshot list c1` | Llista instantànies |

## Configuració, perfils i projectes

| Ordre | Què fa |
| --- | --- |
| `incus config set c1 limits.memory 512MiB` | Fixa una opció |
| `incus config device add c1 d disk source=… path=…` | Afegeix un dispositiu |
| `incus config device override c1 eth0 security.ipv4_filtering=true` | Opció de seguretat al NIC |
| `incus profile create/edit/show/list nom` | Gestiona perfils |
| `incus profile add c1 segur` | Aplica un perfil a una instància |
| `incus project create/switch/list nom` | Gestiona projectes (separar alumnes) |

## Xarxes i ACL

| Ordre | Què fa |
| --- | --- |
| `incus network create x ipv4.address=10.0.0.1/24 ipv4.nat=true` | Pont amb NAT |
| `incus network create x ipv4.address=none ipv6.address=none` | Pont de nivell 2 (sense amfitrió) |
| `incus network acl create a` · `incus network acl rule add a egress action=reject destination=…` | ACL i regles |
| `incus network set x security.acls=a` | Aplica una ACL a una xarxa |

## Imatges i remots

| Ordre | Què fa |
| --- | --- |
| `incus image list images: ubuntu/26.04` | Llista imatges remotes |
| `incus image info images:ubuntu/26.04` | Empremta, mida, propietats |
| `incus remote add centre https://... --protocol=simplestreams` | Afegeix el servidor del centre |
| `incus image export/import` | Exporta / importa imatges a fitxers |

## Diagnòstic

| Ordre | Què fa |
| --- | --- |
| `incus info --show-log c1` | Registre d'una instància |
| `incus monitor` | Esdeveniments del dimoni en viu |
| `incus config show c1 --expanded` | Configuració amb els perfils aplicats |

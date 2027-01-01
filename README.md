# Incus segur

**🌐 Web: <https://diegogonzalez48.github.io/Incus-Segur/>**

Guia pràctica per aprendre **Incus** (contenidors de sistema, contenidors d'aplicació OCI i màquines
virtuals) des de la **ciberseguretat**, amb sistemes de suport llarg: **Ubuntu 26.04 LTS** i
**AlmaLinux 10**. CFGS ASIX, perfil professional en ciberseguretat (material de suport per a 0374, 0378,
C037 i C038). És la continuació de [Vagrant-Segur](https://github.com/diegogonzalez48/Vagrant-Segur).

| Part | Contingut |
| --- | --- |
| [Comença aquí](docs/context-2026.md) | Incus el 2026, instal·lació segura, primers passos, imatges |
| [Aprèn a fons](docs/perfils-cloud-init.md) | Perfils i cloud-init, xarxes i aïllament, seguretat d'Incus |
| [Lab 1](docs/laboratoris/lab01-bastionatge.md) | Bastionatge amb Ansible d'Ubuntu i AlmaLinux (Lynis/OpenSCAP) |
| [Lab 2](docs/laboratoris/lab02-xarxa.md) | Xarxa WAN/LAN/DMZ amb contenidors, nftables i Nmap |
| [Lab 3](docs/laboratoris/lab03-limits.md) | Quotes de CPU, memòria i PID contra la DoS |
| [Lab 4](docs/laboratoris/lab04-privilegiat.md) | Contenidor privilegiat vs no privilegiat |
| [Annexos](docs/annexos/vagrant.md) | Vagrant a l'aula, Proxmox, OpenTofu, xuleta, problemes |

## Exemples

Tots els guions i fitxers de configuració són a [`exemples/`](exemples/). El web els inclou directament
(`pymdownx.snippets`), de manera que el codi del web i el del repositori són sempre el mateix.

```bash
git clone https://github.com/diegogonzalez48/Incus-Segur.git
cd Incus-Segur/exemples/lab02-xarxa
./lab2.sh up        # dins d'un amfitrió Linux amb Incus (o la VM de Vagrant de l'annex A)
```

| Carpeta | Què és |
| --- | --- |
| `installacio` | Instal·lació i inicialització d'Incus (Ubuntu/AlmaLinux) + preconfiguració |
| `primers-passos` | Recorregut per les ordres bàsiques |
| `perfils` | Perfils reutilitzables (`segur`, `web-cloud-init`) i guió per aplicar-los |
| `imatges` | Servidor simplestreams propi i exportació/importació |
| `lab01-bastionatge` | Bastionatge amb Ansible (inventari, playbook, comprovació) |
| `lab02-xarxa` | Topologia WAN/LAN/DMZ (perfils, nodes, provisió, orquestrador) |
| `lab03-limits` | Límits de recursos i proves d'estrès |
| `lab04-privilegiat` | Demostració privilegiat vs no privilegiat (només a la VM de laboratori) |
| `vagrant-incus` | Vagrantfile que aixeca la VM amfitriona d'Incus per a l'aula |
| `opentofu` | Exemple de la infraestructura amb el proveïdor `lxc/incus` |

Si el centre té un servidor d'imatges propi, afegeix-lo amb
`incus remote add centre https://imatges.empresa.lab --protocol=simplestreams`.

## Web

El web es genera amb [Zensical](https://zensical.org/) (successor de Material for MkDocs, que llegeix el
mateix `mkdocs.yml`) i es publica a GitHub Pages automàticament amb cada `push` a `main`.

Per activar-ho la primera vegada: **Settings → Pages → Build and deployment → Source: GitHub Actions**.

## Treballar en local

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install --require-hashes -r requirements.txt
zensical serve          # http://127.0.0.1:8000
```

Les pàgines són fitxers Markdown a `docs/`; el menú es defineix a `mkdocs.yml`.

## Manteniment

El web és estàtic: el risc és a la cadena de construcció (Python, Zensical i les actions), no al servidor.
Aquest repositori comparteix la plantilla de manteniment amb MP07, MP08, MP14, C037, C038, 0374, 0371,
0378, Vagrant-Segur i Docker-CE-Segur.

| Component | Versió fixada | Fi de suport |
| --- | --- | --- |
| Zensical (generador) | 0.1.8 (beta, MIT) | sense data; manté `mkdocs.yml` |
| Python (CI) | 3.14 | 31/10/2030 |
| Runner de GitHub Actions | `ubuntu-26.04` | 29/05/2031 |
| Actions (checkout, setup-python, pages) | fixades per SHA | Node 24: 30/04/2028 |

**Contingut que caduca** (revisar cada setembre): versió d'Incus LTS (la 7.0 té suport fins al juny de
2031; la 6.0 LTS, només seguretat fins al 2029), paquets a Ubuntu 26.04 (Zabbly `lts-7.0`) i a AlmaLinux
10 (COPR de la comunitat, pendent d'EPEL), noms d'imatges del servidor `images:` i versió del proveïdor
`lxc/incus`.

**Automàtic**

- Dependabot obre cada dilluns una PR agrupada si hi ha versions noves (amb 7 dies d'espera).
- El workflow *Auditoria de seguretat* passa `pip-audit` (PyPI i OSV) a cada *push*, PR i l'1 de cada mes, i revisa els enllaços externs.
- Cal tenir actives les alertes de Dependabot i el *secret scanning* amb *push protection* a *Settings → Advanced Security*.

**Revisions manuals**: cada setembre, fusionar les PR pendents i revisar aquesta taula; abans de l'octubre
de 2030, passar a Python 3.15; abans del maig de 2031, canviar el runner a la següent LTS d'Ubuntu.

### Actualitzar les dependències a mà

```bash
pip install pip-tools
pip-compile --generate-hashes --strip-extras --allow-unsafe -o requirements.txt requirements.in
pip-compile --generate-hashes --strip-extras --allow-unsafe -o .github/audit/requirements.txt .github/audit/requirements.in
```

Els dibuixos són a `docs/assets/images/` i es generen amb `python3 eines/dibuixos/genera.py` (només biblioteca estàndard). No es retoquen a mà.

Contingut: [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.ca).

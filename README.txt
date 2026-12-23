# MCIE Supervision 1.0.0 pour Debian 13

**MCIE Supervision : surveillance des serveurs, du réseau et des services, pour Debian 13 « trixie », avec portail web en français, liaison aux annuaires LDAP Synology, OpenLDAP et Active Directory, et ISO d'installation prête à l'emploi.**
Projet communautaire pour les administrateurs systèmes et réseaux — Serge Martins · Martins & Cie · [inframcie.fr](https://inframcie.fr)

> **MCIE Supervision pour Debian 13** « trixie ». Une **version pour Rocky Linux** est prévue prochainement, comme pour MCIE Mail.

**Dépôt** : [https://github.com/mcie-project/mcie-supervision](https://github.com/mcie-project/mcie-supervision) · **ISO** : [Releases](https://github.com/mcie-project/mcie-supervision/releases) · **Problèmes** : [Issues](https://github.com/mcie-project/mcie-supervision/issues) · compte GitHub [mcie-project](https://github.com/mcie-project)

![MCIE Supervision](docs/images/artwork/banner-1600x420.png)

## Sommaire

1. [Les sous-projets](#1-les-sous-projets)
2. [Fonctions](#2-fonctions)
3. [Démarrage rapide](#3-démarrage-rapide)
4. [Créer l'ISO](#4-créer-liso)
5. [Documentation (PDF, HTML, Markdown)](#5-documentation-pdf-html-markdown)
6. [Téléchargements](#6-téléchargements)
7. [Arborescence du dépôt](#7-arborescence-du-dépôt)
8. [Ports et sécurité](#8-ports-et-sécurité)
9. [Commandes](#9-commandes)
10. [Contribuer, licence](#10-contribuer-licence)

## Le but du projet

> **Nouveau** : documentation au format MCIE Mail (9 guides, manuels, annexe d'installation et de mise à jour, guide complet, rapport de projet), installation sans questions de l'ISO (`iso/reponses.cfg`), script de fabrication de l'ISO en une commande, historique des problèmes rencontrés ([CORRECTIFS.md](CORRECTIFS.md)).

> Explication complète du projet : **[PROJET.md](PROJET.md)** · rapport de projet : [PDF](docs/pdf/mcie-supervision-rapport-projet.pdf) / [HTML](docs/html/mcie-supervision-rapport-projet.html) · problèmes rencontrés et correctifs : [CORRECTIFS.md](CORRECTIFS.md).

Offrir, sur **Debian 13**, une application de **surveillance des serveurs, du réseau et des services** auto-hébergée, en français, sans dépendance extérieure : une ISO s'installe sur un PC, un mini-PC ou une machine virtuelle ; un **portail web** pilote tout ; les comptes peuvent venir de l'**annuaire existant** (LDAP Synology, OpenLDAP, Active Directory). MCIE Supervision fait partie de la famille **MCIE** (MCIE Mail, MCIE Server, MCIE ITSM, MCIE Supervision, MCIE Kanban, MCIE Visio, MCIE Cloud) et sert aussi de **support pédagogique** (BTS SIO / SISR).

## 1. Les sous-projets

| Sous-projet | Rôle | Dossier | Adresse |
|---|---|---|---|
| **MCIE Supervision** 1.0.0 | l'application et son portail web | [`mcie-supervision/`](mcie-supervision/) | `https://IP:10970` |
| **ISO MCIE Supervision** | Debian 13 net install + l'application ; assistant du premier démarrage ; installation sans questions | [`iso/`](iso/) | `mcie-supervision-1.0.0-debian-13-amd64-netinst.iso` |
| **Documentation** | 9 guides, 1 annexe, 3 manuels, un guide complet, un rapport de projet : PDF, HTML, Markdown, texte | [`docs/`](docs/) | |

Composants : Debian 13, Python 3 (bibliothèque standard seulement), SQLite, systemd ; `ldap-utils` pour l'annuaire.

## 2. Fonctions

- **Sondes** : ping, port TCP, site web, certificat TLS, DNS, SNMP v1 / v2c, **agent Zabbix** (mode passif), réception de `zabbix_sender`, agent MCIE pour Linux et Windows.
- **Modèles** prêts à l'emploi : Linux, Windows, équipement réseau, site web, serveur DNS ; un changement du modèle met à jour les hôtes reliés.
- **Déclencheurs** avec 6 niveaux de gravité, seuil de rétablissement, absence de données.
- **Problèmes** : prise en compte, commentaires, historique, dépendance entre hôtes, maintenances.
- **Alertes** par courriel ou webhook, avec délai et répétition ; **ouverture d'un ticket dans MCIE ITSM**.
- **Graphiques**, dernières données, historique détaillé puis tendances horaires.
- **Cartes du réseau** à dessiner, avec l'état en direct ; affichage mural.
- **Découverte** du réseau et des interfaces SNMP ; rapport de disponibilité.
- 4 profils, LDAP Synology, OpenLDAP, Active Directory, API avec jetons.

**État des essais de la version 1.0.0** : portail, installation, ping, TCP, HTTP, agent MCIE Linux testés dans un environnement Debian 13 ; protocoles Zabbix et SNMP testés contre des simulateurs écrits pour les tests. Pas encore testé : agents Zabbix et équipements SNMP réels, agent MCIE sous Windows, plus de quelques centaines d'éléments.

## 3. Démarrage rapide

**Sur un Debian 13 existant :**
```
unzip mcie-supervision-1.0.0-debian13.zip && cd mcie-supervision-1.0.0 && sudo sh install.sh --organisation "Mon entreprise"
```
Ajoutez `--demo` pour des données d'exemple. Portail : `https://IP:10970`, utilisateur `admin`. Relancer `sudo sh install.sh` met à jour une installation existante (données conservées, sauvegarde faite avant).

**Avec l'ISO :** téléchargez-la dans les [Releases](https://github.com/mcie-project/mcie-supervision/releases), copiez-la sur une clé USB (Rufus en mode DD, balenaEtcher, Ventoy) et suivez les écrans.

**Avec MCIE Server 2 :** Centre logiciel › *Applications MCIE* › MCIE Supervision › *Installer*.

## 4. Créer l'ISO

```
sudo apt-get install xorriso cpio gzip curl
bash iso/construire-iso.sh            # télécharge et vérifie la dernière netinst Debian 13
# → dist/mcie-supervision-1.0.0-debian-13-amd64-netinst.iso + .sha256 (démarrage BIOS et UEFI)
```
- **Sans cloner** : `sh telechargements/fabriquer-iso-mcie-supervision.sh` (le kit est inclus dans le script).
- **GitHub Actions** : *Actions › ISO › Run workflow*, ou une étiquette `v*` : l'ISO est jointe à la Release ([iso/ISO-RELEASES.md](iso/ISO-RELEASES.md)).
- **Installation sans questions** : `iso/reponses.cfg.exemple` → `iso/reponses.cfg`.

## 5. Documentation (PDF, HTML, Markdown)

| Document | Pour | PDF | HTML |
|---|---|---|---|
| **Manuel 1 — Installer et mettre en service** | tous | [PDF](docs/pdf/mcie-supervision-manuel-1-installation-iso.pdf) | [HTML](docs/html/mcie-supervision-manuel-1-installation-iso.html) |
| **Manuel 2 — MCIE Supervision** | utilisateurs, administrateur | [PDF](docs/pdf/mcie-supervision-manuel-2-mcie-supervision.pdf) | [HTML](docs/html/mcie-supervision-manuel-2-mcie-supervision.html) |
| **Manuel 3 — Créer l'ISO** | mainteneur | [PDF](docs/pdf/mcie-supervision-manuel-3-creation-iso.pdf) | [HTML](docs/html/mcie-supervision-manuel-3-creation-iso.html) |
| **Rapport de projet** | décideurs, formateurs, communauté | [PDF](docs/pdf/mcie-supervision-rapport-projet.pdf) | [HTML](docs/html/mcie-supervision-rapport-projet.html) |
| **Annexe — Guide d'installation et de mise à jour** | tous | [PDF](docs/pdf/mcie-supervision-annexe-installation-mise-a-jour.pdf) | [HTML](docs/html/mcie-supervision-annexe-installation-mise-a-jour.html) |
| **Guide complet** (tous les guides et l'annexe) | — | [PDF](docs/pdf/mcie-supervision-guide-complet.pdf) | [HTML](docs/html/mcie-supervision-guide-complet.html) |

Guides séparés (Markdown, PDF et HTML dans `docs/`) : [0 MCIE Supervision de A à Z](docs/mcie-supervision-00-de-a-a-z.md) · [1 Installation](docs/mcie-supervision-01-installation.md) · [2 Premiers pas](docs/mcie-supervision-02-premiers-pas.md) · [3 Utiliser MCIE Supervision au quotidien](docs/mcie-supervision-03-utilisation.md) · [4 Administration, annuaires et sécurité](docs/mcie-supervision-04-administration.md) · [5 Exploitation au quotidien](docs/mcie-supervision-05-exploitation.md) · [6 Construction de l'ISO](docs/mcie-supervision-06-construction-iso.md) · [7 Guide des points critiques](docs/mcie-supervision-07-points-critiques.md) · [8 Mise en service](docs/mcie-supervision-08-mise-en-service.md) · [Annexe installation et mise à jour](docs/mcie-supervision-annexe-installation-mise-a-jour.md) · [Rapport de projet](docs/mcie-supervision-rapport-projet.md)

Toute la documentation en un fichier : [`telechargements/mcie-supervision-1.0.0-debian13-documentation-pdf-html.zip`](telechargements/).
Régénérer : `pip install markdown weasyprint pillow` puis `python3 docs/outils/construire.py` (ou `bash docs/outils/construire-telechargements.sh` pour la documentation et les téléchargements).

## 6. Téléchargements

Dossier [`telechargements/`](telechargements/) : zips prêts à installer (aussi joints à chaque Release).

| Fichier | Contenu |
|---|---|
| `mcie-supervision-1.0.0-debian13.zip` | MCIE Supervision prête à installer (avec les guides PDF) |
| `mcie-supervision-iso-kit-1.0.0-debian13.zip` | kit de création de l'ISO |
| `fabriquer-iso-mcie-supervision.sh` | script autonome de création de l'ISO (kit inclus) |
| `mcie-supervision-1.0.0-debian13-documentation-pdf-html.zip` | toute la documentation PDF, HTML, Markdown et texte |
| `mcie-supervision-1.0.0-debian13-guide-installation-mise-a-jour.zip` | guide d'installation et de mise à jour (PDF, HTML, Markdown) |
| `RELEASE-v1.0.0.md` | notes de version pour la Release GitHub |
| `SHA256SUMS` | empreintes de tous les fichiers |

## 7. Arborescence du dépôt

```text
mcie-supervision/
├── README.md · PROJET.md · CHANGELOG.md · CORRECTIFS.md · CONTRIBUTING.md · LICENSE
├── mcie-supervision/             l'application : install.sh, code Python 3, web/
├── iso/                   construire-iso.sh, preseed.cfg, reponses.cfg.exemple, mcie/ (questions, premier démarrage, thème),
│                          ISO-RELEASES.md
├── docs/                  guides .md, html/, pdf/, txt/, images/ (captures, artwork/), outils/ (construire.py, construire-telechargements.sh…)
├── tests/                 tests automatiques : python3 tests/test_*.py
├── telechargements/       zips, script de création de l'ISO, documentation complète, SHA256SUMS
├── publier/               publication sur GitHub (Windows : .bat, Linux : .sh)
└── .github/workflows/     iso.yml (tests, construction de l'ISO, Release)
```

## 8. Ports et sécurité

Le portail (10970/TCP, HTTPS) reste sur le réseau local ou derrière un VPN. Le serveur doit pouvoir joindre les machines surveillées : ping, 10050/TCP pour l'agent Zabbix, 161/UDP pour SNMP. Le port de réception de `zabbix_sender` est fermé au départ.

Mots de passe hachés (PBKDF2), double authentification, protection CSRF, service isolé sans droits.

| Port | Service | Ouvert sur Internet |
|---|---|---|
| **10970** | portail MCIE Supervision (HTTPS) | **non** : réseau local ou VPN |
| 22 | SSH | **jamais** : réseau local ou VPN |

Les autres applications MCIE ont chacune leur port : ITSM 10980, Supervision 10970, Kanban 10960, Visio 10950, Cloud 10940, Scolarité 10930, MCIE Server 10990, MCIE Mail 10999.

## 9. Commandes

```text
sudo mcie-supervision-diagnostic                  # vérification complète
sudo mcie-supervision-sauvegarde                  # sauvegarde immédiate (une par jour automatiquement)
sudo mcie-supervision-restaurer ARCHIVE           # restauration
sudo mcie-supervision-certificat CERT CLE         # certificat reconnu (Let's Encrypt…)
sudo sh install.sh [--port P] [--demo]    # installation, mise à jour, réparation
sudo journalctl -u mcie-supervision -n 50         # journal du service
```

## 10. Contribuer, licence

Dépôt : [https://github.com/mcie-project/mcie-supervision](https://github.com/mcie-project/mcie-supervision) — signaler un problème : [Issues](https://github.com/mcie-project/mcie-supervision/issues).

Voir [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md) et [CORRECTIFS.md](CORRECTIFS.md). Joignez le résultat de `sudo mcie-supervision-diagnostic` (il ne contient aucun mot de passe).

**Licence** : MIT ([LICENSE](LICENSE)). MCIE Supervision est une application originale, écrite pour ce projet, sans code d'autres logiciels du même domaine ; elle n'est ni affiliée ni approuvée par leurs auteurs.

## Publier sur GitHub (mainteneur)

Le dossier [`publier/`](publier/) dépose une nouvelle version dans le profil **mcie-project** avec **Git seulement** (aucun autre outil) :

| Système | Commande |
|---|---|
| Windows | mettre `publier-github.bat`, `publier-github.sh` et `MCIE-Supervision-1.0.0-Debian13-depot-github-final.zip` dans un même dossier, puis **double-cliquer** sur `publier-github.bat` (il utilise le Git Bash installé avec Git pour Windows) |
| Linux / macOS | `sh publier-github.sh MCIE-Supervision-1.0.0-Debian13-depot-github-final.zip` |

Le dépôt doit exister (https://github.com/new : propriétaire `mcie-project`, nom `mcie-supervision`, Public, **sans** README ni licence). Le script clone le dépôt, remplace les fichiers par ceux du zip dans un **nouveau commit** (historique conservé), pose l'étiquette `v1.0.0` et pousse. La connexion à GitHub s'ouvre dans le navigateur sous Windows ; sous Linux, git demande l'utilisateur et un jeton d'accès (cases `repo` et `workflow`). L'étiquette lance le workflow **ISO** : la Release « MCIE Supervision v1.0.0 pour Debian 13 » est créée avec l'ISO et les fichiers de `telechargements/`.

**Nouvelle version** : changez `VERSION="…"` dans `mcie-supervision/install.sh` (et dans le code de l'application), ajoutez-la dans `CHANGELOG.md` avec un fichier `RELEASE-vX.Y.Z.md`, lancez `bash docs/outils/construire-telechargements.sh`, puis faites le zip du dépôt et publiez-le comme ci-dessus.

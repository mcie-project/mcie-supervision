# Problèmes rencontrés et correctifs — évolution du projet MCIE Supervision pour Debian 13

> Ce document retrace les problèmes réellement rencontrés pendant le développement et les essais (Debian 13 en environnement d'essai, navigateurs Chrome, serveurs de laboratoire), leur cause et la correction apportée. Il complète le [CHANGELOG](CHANGELOG.md) et le [rapport de projet](docs/pdf/mcie-supervision-rapport-projet.pdf). Signaler un nouveau problème : [Issues](https://github.com/mcie-project/mcie-supervision/issues) avec le résultat de `sudo mcie-supervision-diagnostic`.

| # | Version | Problème constaté | Cause | Correctif |
|---|---|---|---|---|
| 1 | 1.0.0 | Aucune ISO dans la Release GitHub après la publication | la Release n'était créée qu'à la toute fin du workflow : un test en échec sur le serveur de GitHub (MCIE Cloud : Pillow absent) ou une construction pas encore finie (15 à 25 minutes) ne laissaient rien dans *Releases* | workflow refait : Release créée tout de suite avec les téléchargements, ISO ajoutée à la fin de la construction, tests à part (ils ne bloquent plus l'ISO), relance possible par *Actions › ISO › Run workflow* ; le script de publication s'arrête si l'étiquette est refusée |
| 2 | 1.0.0 | Deux applications MCIE sur le même serveur se gênaient | toutes les premières versions proposaient le même port | un port par application : ITSM 10980, Supervision 10970, Kanban 10960, Visio 10950, Cloud 10940, Scolarité 10930 (option `--port` pour en choisir un autre) |
| 3 | 1.0.0 | Derrière un proxy inverse, le journal et le blocage après 5 essais voyaient tous les clients avec l'adresse 127.0.0.1 | l'adresse du client n'était lue que sur la connexion TCP | l'en-tête `X-Forwarded-For` est pris en compte, seulement quand la connexion vient de 127.0.0.1 ou ::1 |
| 4 | 1.0.0 | Un champ de recherche à liste (personne, matériel…) affichait parfois les résultats d'une frappe précédente | deux réponses du serveur arrivaient dans le désordre | chaque recherche est numérotée ; une réponse périmée est ignorée |
| 5 | 1.0.0 | Nom de fichier et script Windows de publication illisibles pour une application au nom accentué | accents dans les noms de fichiers et dans le `.bat` (page de code de la console Windows) | noms de fichiers et `publier-github.bat` en ASCII |
| 6 | 1.0.0 | Les sondes ping échouaient alors que la machine répondait | le service, sans droits, n'avait pas le droit d'ouvrir une socket ICMP | l'installation règle `net.ipv4.ping_group_range` pour le groupe du service |
| 7 | 1.0.0 | Les courbes reliaient des mesures séparées par une longue coupure | aucune détection des trous dans les données | un trou est détecté à partir de l'intervalle habituel (centile) : la courbe est interrompue |
| 8 | 1.0.0 | Sur la carte, un simple clic sur un hôte était pris pour un déplacement | seuil de glisser-déposer nul | un déplacement commence seulement après quelques pixels |
| 9 | 1.0.0 | Le champ date et heure des maintenances était coupé | largeur fixe trop faible pour `datetime-local` | largeur adaptée au contenu |
| 10 | 1.0.0 | L'installeur de l'agent Windows affichait des caractères faux | script PowerShell enregistré sans marque UTF-8 | scripts `.ps1` en UTF-8 avec BOM |

## Points ouverts

- **Active Directory** et **LDAP Server du Synology** : pas encore essayés sur un vrai contrôleur de domaine ni sur le NAS.
- **ISO** : construite et vérifiée par le kit (images BIOS et UEFI) ; recette prévue sur machine physique et sous VMware Workstation Pro.
- **Version pour Rocky Linux** : prévue, comme pour MCIE Mail.

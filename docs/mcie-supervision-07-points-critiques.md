> **MCIE Supervision 1.0.0** · Guide 7 · 23 décembre 2026 · [PDF](pdf/mcie-supervision-07-points-critiques.pdf) · [HTML](html/mcie-supervision-07-points-critiques.html)

# Guide des points critiques

Ce guide rassemble les **blocages réellement rencontrés** pendant la mise au point de MCIE Supervision et des autres applications MCIE, avec pour chacun le symptôme, la cause et la solution, puis les points à surveiller en service. Commencez ici quand « ça ne marche pas ». L'historique daté est dans `CORRECTIFS.md`.

## 1. Les blocages rencontrés pendant la mise au point

| # | Symptôme | Cause | Solution |
|---|---|---|---|
| 1 | Aucune ISO dans la Release GitHub après la publication | la Release n'était créée qu'à la toute fin du workflow : un test en échec sur le serveur de GitHub (MCIE Cloud : Pillow absent) ou une construction pas encore finie (15 à 25 minutes) ne laissaient rien dans *Releases* | workflow refait : Release créée tout de suite avec les téléchargements, ISO ajoutée à la fin de la construction, tests à part (ils ne bloquent plus l'ISO), relance possible par *Actions › ISO › Run workflow* ; le script de publication s'arrête si l'étiquette est refusée |
| 2 | Deux applications MCIE sur le même serveur se gênaient | toutes les premières versions proposaient le même port | un port par application : ITSM 10980, Supervision 10970, Kanban 10960, Visio 10950, Cloud 10940, Scolarité 10930 (option `--port` pour en choisir un autre) |
| 3 | Derrière un proxy inverse, le journal et le blocage après 5 essais voyaient tous les clients avec l'adresse 127.0.0.1 | l'adresse du client n'était lue que sur la connexion TCP | l'en-tête `X-Forwarded-For` est pris en compte, seulement quand la connexion vient de 127.0.0.1 ou ::1 |
| 4 | Un champ de recherche à liste (personne, matériel…) affichait parfois les résultats d'une frappe précédente | deux réponses du serveur arrivaient dans le désordre | chaque recherche est numérotée ; une réponse périmée est ignorée |
| 5 | Nom de fichier et script Windows de publication illisibles pour une application au nom accentué | accents dans les noms de fichiers et dans le `.bat` (page de code de la console Windows) | noms de fichiers et `publier-github.bat` en ASCII |
| 6 | Les sondes ping échouaient alors que la machine répondait | le service, sans droits, n'avait pas le droit d'ouvrir une socket ICMP | l'installation règle `net.ipv4.ping_group_range` pour le groupe du service |
| 7 | Les courbes reliaient des mesures séparées par une longue coupure | aucune détection des trous dans les données | un trou est détecté à partir de l'intervalle habituel (centile) : la courbe est interrompue |
| 8 | Sur la carte, un simple clic sur un hôte était pris pour un déplacement | seuil de glisser-déposer nul | un déplacement commence seulement après quelques pixels |
| 9 | Le champ date et heure des maintenances était coupé | largeur fixe trop faible pour `datetime-local` | largeur adaptée au contenu |
| 10 | L'installeur de l'agent Windows affichait des caractères faux | script PowerShell enregistré sans marque UTF-8 | scripts `.ps1` en UTF-8 avec BOM |

## 2. Les points à surveiller

| Point | Pourquoi | Que faire |
|---|---|---|
| **Le port** 10970 | chaque application MCIE a le sien ; un autre service sur ce port empêche le démarrage | `sudo ss -ltnp | grep 10970` ; sinon `sudo sh install.sh --port AUTRE` |
| **HTTPS obligatoire** | le portail n'écoute qu'en HTTPS | l'adresse commence par `https://` ; l'avertissement du navigateur disparaît avec un certificat reconnu (`sudo mcie-supervision-certificat`) |
| **L'heure du serveur** | la double authentification et les certificats en dépendent | `timedatectl` : « System clock synchronized: yes » |
| **Le pare-feu** | un pare-feu actif bloque le port | ouvrez 10970/TCP pour le réseau local seulement ; jamais vers Internet sans VPN ou proxy inverse |
| **Les sauvegardes** | elles sont sur le même disque que les données | copiez `/var/lib/mcie-supervision/sauvegardes` sur une autre machine (NAS) |
| **Le compte `admin`** | seul compte local garanti si l'annuaire tombe | gardez son mot de passe ; `sudo mcie-supervision-motdepasse admin` en dernier recours |

## 3. Dépannage

| Problème | Solution |
|---|---|
| Le portail ne s'ouvre pas | `sudo mcie-supervision-diagnostic`, puis `sudo journalctl -u mcie-supervision -n 50`. L'adresse commence bien par `https://`. |
| Mot de passe administrateur perdu | `sudo mcie-supervision-motdepasse` |
| « Trop d'essais » | attendre 15 minutes, ou `sudo systemctl restart mcie-supervision` |
| L'annuaire ne répond pas | se connecter avec `admin`, puis **Réglages › Annuaire › Tester** |
| Aucun courriel | **Système et sauvegardes** affiche l'erreur de chaque envoi |
| Le ping échoue avec « non autorisé » | relancez `sudo sh install.sh`, ou vérifiez `/etc/sysctl.d/90-mcie-supervision.conf` |
| L'agent est refusé (401) | l'hôte a un nouveau jeton, ou il n'est plus surveillé |
| SNMP : pas de réponse | vérifiez la communauté, le port 161/UDP et la liste des adresses autorisées sur l'équipement |

Pour une demande d'aide, joignez le résultat de `sudo mcie-supervision-diagnostic` (il ne contient aucun mot de passe) à une *Issue* : https://github.com/mcie-project/mcie-supervision/issues

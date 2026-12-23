> **MCIE Supervision 1.0.0** · Guide 0 · 23 décembre 2026 · [PDF](pdf/mcie-supervision-00-de-a-a-z.pdf) · [HTML](html/mcie-supervision-00-de-a-a-z.html)

# MCIE Supervision de A à Z

**MCIE Supervision 1.0.0** : surveillance des serveurs, du réseau et des services, pour **Debian 13 « trixie »**. Un portail web en français, en HTTPS sur le port **10970**, sans dépendance externe : Python 3, SQLite et systemd. Il s'installe par une ISO prête à l'emploi, par un zip sur une Debian 13 existante, ou depuis **MCIE Server 2**.

![MCIE Supervision](images/artwork/banner-1600x420.png)

## 1. Le parcours

| Étape | Quoi | Guide |
|---|---|---|
| 1 | Télécharger ou fabriquer l'ISO, la copier sur une clé USB | 6 |
| 2 | Installer : ISO, zip ou MCIE Server 2 | 1 |
| 3 | Premier démarrage, adresse fixe, mot de passe `admin` | 8 |
| 4 | Première connexion à `https://IP:10970` | 2 |
| 5 | Comptes, annuaire, courriel, double authentification | 4 |
| 6 | Utiliser l'application | guides suivants |
| 7 | Sauvegardes, mises à jour, supervision | 5 |
| 8 | En cas de problème | 7 |

## 2. Ce que fait MCIE Supervision

MCIE Supervision surveille les serveurs, le réseau et les services, prévient en cas de panne et garde l'historique des mesures.

- **Sondes** : ping, port TCP, site web, certificat TLS, DNS, SNMP v1 / v2c, **agent Zabbix** (mode passif), réception de `zabbix_sender`, agent MCIE pour Linux et Windows.
- **Modèles** prêts à l'emploi : Linux, Windows, équipement réseau, site web, serveur DNS ; un changement du modèle met à jour les hôtes reliés.
- **Déclencheurs** avec 6 niveaux de gravité, seuil de rétablissement, absence de données.
- **Problèmes** : prise en compte, commentaires, historique, dépendance entre hôtes, maintenances.
- **Alertes** par courriel ou webhook, avec délai et répétition ; **ouverture d'un ticket dans MCIE ITSM**.
- **Graphiques**, dernières données, historique détaillé puis tendances horaires.
- **Cartes du réseau** à dessiner, avec l'état en direct ; affichage mural.
- **Découverte** du réseau et des interfaces SNMP ; rapport de disponibilité.
- 4 profils, LDAP Synology, OpenLDAP, Active Directory, API avec jetons.

L'application est écrite en Python 3 et enregistre ses données dans une base SQLite. C'est une **application originale** : elle reprend les grandes idées d'outils comme Zabbix, sans contenir de code de Zabbix, et n'est ni affiliée ni approuvée par ses auteurs.

### Ce que MCIE Supervision ne fait pas (version 1.0.0)

- SNMP v3 et réception des traps SNMP ;
- agent Zabbix en mode actif ;
- répartition sur plusieurs serveurs (proxy) ;
- il n'y a pas de reprise directe d'une base Zabbix.

**État des essais** : portail, installation, ping, TCP, HTTP, agent MCIE Linux testés dans un environnement Debian 13 ; protocoles Zabbix et SNMP testés contre des simulateurs écrits pour les tests. Pas encore testé : agents Zabbix et équipements SNMP réels, agent MCIE sous Windows, plus de quelques centaines d'éléments.

## 3. Les règles d'or

> **Le portail reste sur le réseau local** (ou derrière un VPN). N'ouvrez jamais le port 10970 sur Internet sans protection.

> **Sauvegardez hors du serveur** : une copie quotidienne est faite sur place ; recopiez-la sur un NAS ou un disque externe.

> **Une mise à jour garde tout** : configuration, comptes et données ; une sauvegarde est faite juste avant.

## 4. Où trouver quoi

| Besoin | Où |
|---|---|
| Adresse du portail | `https://IP:10970` (affichée à la fin de l'installation) |
| Vérifier tout | `sudo mcie-supervision-diagnostic` |
| Sauvegarder / restaurer | `sudo mcie-supervision-sauvegarde` · `sudo mcie-supervision-restaurer ARCHIVE` |
| Configuration | `/etc/mcie-supervision/app.json` |
| Données | `/var/lib/mcie-supervision` |
| Journal du service | `sudo journalctl -u mcie-supervision` |
| Signaler un problème | https://github.com/mcie-project/mcie-supervision/issues |

## 5. Ports et sécurité

Le portail (10970/TCP, HTTPS) reste sur le réseau local ou derrière un VPN. Le serveur doit pouvoir joindre les machines surveillées : ping, 10050/TCP pour l'agent Zabbix, 161/UDP pour SNMP. Le port de réception de `zabbix_sender` est fermé au départ.

Mots de passe hachés (PBKDF2), double authentification, protection CSRF, service isolé sans droits.

## 6. Les guides

| N° | Guide | Contenu |
|---|---|---|
| 1 | Installation | Configuration requise, installation sur une Debian 13 existante ou par l'ISO, certificat, mise à jour, désinstallation |
| 2 | Premiers pas | Première connexion, écran d'accueil, menus et réglages de base |
| 3 | Utiliser MCIE Supervision au quotidien | Les mesures, L'agent MCIE, Déclencheurs et problèmes, Alertes et MCIE ITSM, Graphiques, cartes et disponibilité |
| 4 | Administration, annuaires et sécurité | Comptes et annuaire |
| 5 | Exploitation au quotidien | Commandes, sauvegardes, mises à jour, journaux, supervision, intégration à MCIE Server 2 |
| 6 | Construction de l'ISO | Fabriquer, tester et publier l'ISO Debian 13 de MCIE Supervision |
| 7 | Guide des points critiques | Les blocages réellement rencontrés et les points à surveiller — symptôme, cause, solution |
| 8 | Mise en service | Du premier démarrage à la liste de contrôle finale |

Annexe : **Guide d'installation et de mise à jour**. Manuels : 1 — Installer et mettre en service ; 2 — MCIE Supervision ; 3 — Créer l'ISO.

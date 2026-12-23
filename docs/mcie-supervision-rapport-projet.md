> **MCIE Supervision 1.0.0** · Rapport de projet · 23 décembre 2026 · [PDF](pdf/mcie-supervision-rapport-projet.pdf) · [HTML](html/mcie-supervision-rapport-projet.html)

# Le projet MCIE Supervision

## Le but
Donner aux petites structures et aux formations SISR une supervision complète, en français, qui s'installe en quelques minutes et dont le code reste lisible.

## Sa place dans la famille MCIE
| Projet | Rôle | Port |
|---|---|---|
| MCIE Server | serveur d'entreprise | 10990 |
| MCIE Mail | messagerie et webmail | 10999, 10445 |
| MCIE ITSM | assistance, parc et gestion | 10980 |
| MCIE Supervision | surveillance des serveurs et du réseau | 10970 |
| MCIE Kanban | gestion de projets | 10960 |
| MCIE Visio | visioconférence | 10950 |
| MCIE Cloud | fichiers, agendas et contacts | 10940 |
| MCIE Scolarité | emplois du temps, absences et notes | 10930 |

Chaque application a son port, son compte système et ses données : elles peuvent être installées sur le même serveur.

## Architecture
| Dossier | Rôle |
|---|---|
| `mcsocle/` | socle commun aux applications MCIE : base SQLite, comptes, LDAP / Active Directory, courriel, sauvegardes, serveur HTTPS |
| `appli/` | ce qui est propre à MCIE Supervision |
| `web/` | interface : `socle.js` (commun) et `app.js` (propre à l'application) |

`appli/sondes.py` contient les mesures (ping, TCP, HTTP, DNS, SNMP, Zabbix) ; `appli/moteur.py` la planification, les déclencheurs et les alertes ; `appli/api.py` les pages. Les agents sont dans `agents/`.

## Pistes pour la suite
- SNMP v3 et réception des traps SNMP ;
- agent Zabbix en mode actif ;
- tableaux de bord personnalisables.

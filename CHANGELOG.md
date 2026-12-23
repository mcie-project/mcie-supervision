# Historique des versions

## 1.0.0

- Dépôt au format de MCIE Mail : documentation au format MCIE Mail (9 guides, manuels, annexe d'installation et de mise à jour, guide complet, rapport de projet), installation sans questions de l'ISO (`iso/reponses.cfg`), script de fabrication de l'ISO en une commande, historique des problèmes rencontrés ([CORRECTIFS.md](CORRECTIFS.md)).
Première version de MCIE Supervision.

- **Sondes** : ping, port TCP, site web, certificat TLS, DNS, SNMP v1 / v2c, **agent Zabbix** (mode passif), réception de `zabbix_sender`, agent MCIE pour Linux et Windows.
- **Modèles** prêts à l'emploi : Linux, Windows, équipement réseau, site web, serveur DNS ; un changement du modèle met à jour les hôtes reliés.
- **Déclencheurs** avec 6 niveaux de gravité, seuil de rétablissement, absence de données.
- **Problèmes** : prise en compte, commentaires, historique, dépendance entre hôtes, maintenances.
- **Alertes** par courriel ou webhook, avec délai et répétition ; **ouverture d'un ticket dans MCIE ITSM**.
- **Graphiques**, dernières données, historique détaillé puis tendances horaires.
- **Cartes du réseau** à dessiner, avec l'état en direct ; affichage mural.
- **Découverte** du réseau et des interfaces SNMP ; rapport de disponibilité.
- 4 profils, LDAP Synology, OpenLDAP, Active Directory, API avec jetons.

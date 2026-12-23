# MCIE Supervision 1.0.0 pour Debian 13

Première version : surveillance des serveurs, du réseau et des services.

- **Sondes** : ping, port TCP, site web, certificat TLS, DNS, SNMP v1 / v2c, **agent Zabbix** (mode passif), réception de `zabbix_sender`, agent MCIE pour Linux et Windows.
- **Modèles** prêts à l'emploi : Linux, Windows, équipement réseau, site web, serveur DNS ; un changement du modèle met à jour les hôtes reliés.
- **Déclencheurs** avec 6 niveaux de gravité, seuil de rétablissement, absence de données.
- **Problèmes** : prise en compte, commentaires, historique, dépendance entre hôtes, maintenances.
- **Alertes** par courriel ou webhook, avec délai et répétition ; **ouverture d'un ticket dans MCIE ITSM**.
- **Graphiques**, dernières données, historique détaillé puis tendances horaires.
- **Cartes du réseau** à dessiner, avec l'état en direct ; affichage mural.
- **Découverte** du réseau et des interfaces SNMP ; rapport de disponibilité.
- 4 profils, LDAP Synology, OpenLDAP, Active Directory, API avec jetons.

## Installer

```
unzip mcie-supervision-1.0.0-debian13.zip && cd mcie-supervision-1.0.0 && sudo sh install.sh
```

Portail : `https://IP:10970`, utilisateur `admin`. Ajoutez `--demo` pour des données d'exemple. L'ISO installe Debian 13 et l'application en même temps.

## État des essais

portail, installation, ping, TCP, HTTP, agent MCIE Linux testés dans un environnement Debian 13 ; protocoles Zabbix et SNMP testés contre des simulateurs écrits pour les tests. Pas encore testé : agents Zabbix et équipements SNMP réels, agent MCIE sous Windows, plus de quelques centaines d'éléments.

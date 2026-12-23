---
numero: 3
titre: Utiliser MCIE Supervision au quotidien
sous: Les mesures, L'agent MCIE, Déclencheurs et problèmes, Alertes et MCIE ITSM, Graphiques, cartes et disponibilité
image: probleme.png
---
# Utiliser MCIE Supervision au quotidien

## 1. Les mesures

| Sonde | Ce qu'elle mesure | Cible à indiquer |
|---|---|---|
| Ping | réponse, temps, pertes | `etat`, `temps` ou `perte` |
| Port TCP | le port répond-il ? temps de connexion | `22` ou `{ADRESSE}:443` |
| Site web | code HTTP, temps, présence d'un texte | adresse complète |
| Certificat | jours restants | `{ADRESSE}:443` |
| DNS | temps de réponse du serveur | nom à résoudre |
| SNMP v1 / v2c | n'importe quel OID numérique | `1.3.6.1.2.1.1.3.0` |
| Agent Zabbix | clé de l'agent, mode passif | `system.cpu.util` |
| Agent MCIE, zabbix_sender | valeurs envoyées par la machine | clé reçue |

**Débit d'un commutateur** : dans la fiche de l'hôte, **Interfaces SNMP…** liste les ports et crée les éléments « reçu », « envoyé » et « état du lien ».

`{ADRESSE}` et `{HOTE}` sont remplacés par ceux de l'hôte. Une modification dans un modèle est reportée sur tous les hôtes reliés.

## 2. L'agent MCIE

L'agent envoie chaque minute processeur, mémoire, disques, réseau et services. C'est la machine qui appelle le serveur : aucun port n'est à ouvrir chez elle.

Créez l'hôte, reliez le modèle **Linux, agent MCIE** ou **Windows, agent MCIE**, puis copiez la commande affichée dans sa fiche. Les fichiers se téléchargent dans **Configuration › Agents**.

```
sudo sh installer-agent.sh https://SERVEUR:10970 JETON EMPREINTE
```

Sous Windows, dans PowerShell ouvert en administrateur :

```
powershell -ExecutionPolicy Bypass -File installer-agent.ps1 -Serveur https://SERVEUR:10970 -Jeton JETON -Empreinte EMPREINTE
```

Le jeton est propre à chaque hôte. L'empreinte identifie le certificat du serveur : si vous changez de certificat, réinstallez l'agent avec la nouvelle. La version Windows n'a pas encore été essayée sur une vraie machine.

## 3. Déclencheurs et problèmes

Un déclencheur compare une mesure à un seuil : dernière valeur, moyenne, minimum ou maximum sur une durée, changement, texte, ou **absence de données**. Le **seuil de rétablissement** évite les alertes en rafale : alerte à 90 %, fin à 85 %.

Un problème peut être pris en compte, commenté ou fermé. Les alertes sont retenues pendant une **maintenance**, et quand l'hôte dont une machine dépend est lui-même en panne.

![Problème](images/probleme.png)

## 4. Alertes et MCIE ITSM

Trois moyens : courriel, webhook (JSON) ou **ticket MCIE ITSM**. Pour les tickets, créez un jeton dans MCIE ITSM (**Administration › Jetons d'API**), puis indiquez ici son adresse `https://IP:10980` et le jeton. Un problème ouvre un ticket, son rétablissement y ajoute un suivi.

**Attendre** ignore les coupures plus courtes que la durée choisie. **Répéter** relance tant que personne n'a pris le problème en compte.

## 5. Graphiques, cartes et disponibilité

- **Dernières données** : cochez plusieurs lignes puis **Comparer la sélection**.
- **Cartes du réseau** : bouton **Modifier**, ajoutez les hôtes, déplacez-les, reliez-les, puis affichez un débit sur un lien.
- **Plein écran** : pour un écran mural, la page se rafraîchit seule. Échap pour revenir.
- **Disponibilité** : pourcentage par hôte sur la période, maintenances exclues.

![Carte](images/carte.png)

L'historique détaillé est gardé 14 jours et les tendances horaires un an ; ces durées se changent dans **Réglages › Mesures**.

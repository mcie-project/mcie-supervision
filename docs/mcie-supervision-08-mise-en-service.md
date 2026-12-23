> **MCIE Supervision 1.0.0** · Guide 8 · 23 décembre 2026 · [PDF](pdf/mcie-supervision-08-mise-en-service.pdf) · [HTML](html/mcie-supervision-08-mise-en-service.html)

# Mise en service

Ce guide suit un serveur **du premier démarrage à la liste de contrôle finale**. Comptez une demi-heure.

## 1. Le premier démarrage

Après l'installation par l'ISO, l'assistant s'ouvre sur l'écran du serveur :

1. **Clavier** : vérifiez la disposition (en France : AZERTY) — elle sert aux mots de passe.
2. **Réseau** : gardez l'adresse obtenue ou fixez-la. Un serveur doit garder **la même adresse IP** : réservez-la sur la box ou le DHCP, ou choisissez une adresse fixe.
3. **Organisation** : le nom affiché dans le portail et les courriels.
4. **Mot de passe** du compte `admin` : 12 caractères minimum.
5. **Données d'exemple** : oui pour découvrir ou former, non pour la production.

L'assistant affiche ensuite l'adresse du portail : `https://IP:10970`. Avec `iso/reponses.cfg`, ces questions sont sautées (guide « Construction de l'ISO »).

## 2. Première connexion

Ouvrez `https://IP:10970` depuis un poste du réseau. Le navigateur prévient que le certificat n'est pas reconnu : c'est normal tant que vous n'avez pas installé le vôtre. Connectez-vous avec `admin`.

## 3. Sécuriser le compte administrateur

- Activez la **double authentification** (menu du compte) avec une application TOTP (Google Authenticator, Aegis, FreeOTP…).
- Créez un compte nominatif pour chaque administrateur ; gardez `admin` en secours.

## 4. Installer un certificat reconnu

```
sudo mcie-supervision-certificat /etc/letsencrypt/live/NOM/fullchain.pem /etc/letsencrypt/live/NOM/privkey.pem
```

Le nom DNS doit pointer vers le serveur. Le détail (renouvellement automatique) est dans le guide « Installation ».

## 5. Brancher l'annuaire et le courriel

- **Annuaire** (LDAP Synology, OpenLDAP, Active Directory) : *Réglages › Annuaire* › **Tester** › **Synchroniser**.
- **Courriel** : avec MCIE Mail, serveur `mail.inframcie.fr`, port **587**, STARTTLS, boîte dédiée ; **Envoyer un essai**.

## 6. Mettre les sauvegardes à l'abri

Une sauvegarde est faite chaque jour dans `/var/lib/mcie-supervision/sauvegardes`. Programmez une copie vers le NAS :

```
sudo rsync -a /var/lib/mcie-supervision/sauvegardes/ utilisateur@smnas01:/volume1/sauvegardes/mcie-supervision/
```

## 7. Liste de contrôle finale

| Vérification | Commande ou endroit | Attendu |
|---|---|---|
| service démarré | `systemctl is-active mcie-supervision` | `active` |
| diagnostic | `sudo mcie-supervision-diagnostic` | aucun point en erreur |
| port | `sudo ss -ltnp | grep 10970` | `mcie-supervision` à l'écoute |
| portail | `https://IP:10970` | page de connexion |
| double authentification | menu du compte | activée pour les administrateurs |
| certificat | cadenas du navigateur | reconnu (ou auto-signé accepté en connaissance de cause) |
| annuaire | *Réglages › Annuaire › Tester* | connexion réussie |
| courriel | *Envoyer un essai* | message reçu |
| sauvegarde | `ls /var/lib/mcie-supervision/sauvegardes` | une archive du jour, copiée ailleurs |
| restauration testée | `sudo mcie-supervision-restaurer ARCHIVE` sur une machine d'essai | données retrouvées |

## 8. Réparer

Relancer `sudo sh install.sh` dans le dossier de l'application répare une installation abîmée sans toucher aux données (une sauvegarde est faite avant).

> **MCIE Supervision 1.0.0** · Guide 4 · 23 décembre 2026 · [PDF](pdf/mcie-supervision-04-administration.pdf) · [HTML](html/mcie-supervision-04-administration.html)

# Administration, annuaires et sécurité

## 1. Comptes et annuaire

Les comptes locaux se créent dans **Administration › Utilisateurs**, un par un ou par import CSV.

Pour utiliser votre annuaire, ouvrez **Réglages › Annuaire** et choisissez le type : les attributs sont remplis automatiquement.

| Réglage | Synology LDAP Server | Active Directory |
|---|---|---|
| Adresse | `ldaps://192.168.0.10:636` | `ldaps://dc01.martinscie.lan:636` |
| Base | `dc=martinscie,dc=lan` | `dc=martinscie,dc=lan` |
| Compte de lecture | `uid=root,cn=users,dc=martinscie,dc=lan` | `lecture@martinscie.lan` |
| Identifiant | `uid` | `sAMAccountName` |

Enregistrez, cliquez sur **Tester**, puis sur **Synchroniser les comptes**. Sans synchronisation, chaque fiche est créée à la première connexion. Un compte local n'est jamais repris par un compte d'annuaire du même nom : `admin` reste utilisable si l'annuaire est en panne.

**Courriel** : pour MCIE Mail, indiquez le serveur `mail.inframcie.fr`, le port 587 et STARTTLS, avec une boîte dédiée. **Envoyer un essai** vérifie le réglage.

> **MCIE Supervision 1.0.0** · Guide 6 · 23 décembre 2026 · [PDF](pdf/mcie-supervision-06-construction-iso.pdf) · [HTML](html/mcie-supervision-06-construction-iso.html)

# Construction de l'ISO

L'ISO **`mcie-supervision-1.0.0-debian-13-amd64-netinst.iso`** est l'ISO **net install officielle de Debian 13**, à laquelle sont ajoutés MCIE Supervision, une préconfiguration de l'installeur et un assistant du premier démarrage. Elle démarre en **BIOS et en UEFI** et se copie sur une clé USB comme l'ISO Debian.

![Menu de démarrage](images/artwork/splash-1024x768.png)

## 1. Ce que contient le kit

| Fichier | Rôle |
|---|---|
| `iso/construire-iso.sh` | construit l'ISO à partir de la netinst Debian 13 |
| `iso/preseed.cfg` | préconfiguration : langue, clavier, réseau, miroir, logiciels, copie de l'application |
| `iso/mcie/questions.sh`, `iso/mcie/mcie.templates` | écran MCIE avant le partitionnement : présentation et configuration requise |
| `iso/mcie/premier-demarrage.sh`, `iso/mcie/mcie-premier-demarrage.service` | assistant du premier démarrage : clavier, réseau, organisation, mot de passe, données d'exemple |
| `iso/mcie/theme/` | menus de démarrage aux couleurs MCIE |
| `iso/reponses.cfg.exemple` | modèle d'installation sans questions |

## 2. Fabriquer l'ISO sur Debian, Ubuntu ou WSL

```
sudo apt-get install xorriso cpio gzip curl
bash iso/construire-iso.sh                                 # télécharge et vérifie la dernière netinst Debian 13
bash iso/construire-iso.sh debian-13.X.0-amd64-netinst.iso  # ou avec une netinst déjà téléchargée
```

Résultat : `dist/mcie-supervision-1.0.0-debian-13-amd64-netinst.iso`, son `.sha256` et le journal `.log`. Trois méthodes d'assemblage sont essayées dans l'ordre ; l'ISO n'est gardée que si elle contient bien les **deux images de démarrage** (BIOS et UEFI). Variables utiles : `OUT` (dossier de sortie), `CACHE`, `MIRROR`.

## 3. En une commande, sans cloner le dépôt

Le dossier `telechargements/` contient **`fabriquer-iso-mcie-supervision.sh`** : le kit complet y est inclus.

```
sh fabriquer-iso-mcie-supervision.sh                                 # télécharge la netinst
sh fabriquer-iso-mcie-supervision.sh debian-13.X.0-amd64-netinst.iso
```

## 4. Par GitHub Actions

Une **étiquette** `vX.Y.Z` (posée par `publier/publier-github`) lance le workflow **ISO** :

1. la **Release** est créée tout de suite avec les fichiers de `telechargements/` ;
2. la netinst officielle Debian 13 est téléchargée et vérifiée, l'ISO est construite ;
3. l'**ISO** et son `.sha256` sont ajoutés à la Release (15 à 25 minutes après l'étiquette).

*Actions › ISO › Run workflow* (case « publier » cochée) refait tout sans repousser d'étiquette : c'est la marche à suivre si l'ISO manque dans la Release. Les tests automatiques tournent dans une tâche à part et n'empêchent plus la publication. Voir `iso/ISO-RELEASES.md`.

## 5. Installation sans questions

Copiez `iso/reponses.cfg.exemple` en **`iso/reponses.cfg`**, remplissez `ORGANISATION`, `MOT_DE_PASSE` (12 caractères minimum) et `DONNEES_EXEMPLE`, puis construisez l'ISO. Au premier démarrage, MCIE Supervision s'installe sans rien demander ; le fichier est effacé du serveur juste après. `iso/reponses.cfg` est exclu du dépôt (`.gitignore`) : ne le publiez jamais, il contient un mot de passe.

## 6. Copier sur une clé et tester

- **Clé USB** : Rufus en mode **DD**, balenaEtcher, Ventoy, ou `sudo dd if=mcie-supervision-1.0.0-debian-13-amd64-netinst.iso of=/dev/sdX bs=4M status=progress`.
- **VMware Workstation Pro** : *Debian 12.x 64 bits* (ou plus récent), **2 Go** de mémoire, **20 Go** de disque, carte réseau en *pont* (pour avoir une adresse du réseau local), micrologiciel **UEFI** ou BIOS au choix.
- **VirtualBox / Proxmox / Hyper-V (génération 2, démarrage sécurisé désactivé)** : mêmes valeurs.

## 7. Publier l'ISO

Une ISO (environ 800 Mo) dépasse la limite de 100 Mo par fichier de GitHub : elle va dans les **Releases** (https://github.com/mcie-project/mcie-supervision/releases), jamais dans le dépôt. Voir `iso/ISO-RELEASES.md`.

## 8. Problèmes de construction

| Message | Solution |
|---|---|
| `xorriso : commande introuvable` | `sudo apt-get install xorriso cpio gzip curl` |
| « images d'amorçage : 1 (attendu : 2) » | l'ISO d'origine n'est pas la netinst amd64 officielle : prenez `debian-13.X.0-amd64-netinst.iso` |
| somme SHA-256 différente | téléchargement abîmé : supprimez le dossier `.cache` et relancez |
| la clé ne démarre pas en UEFI | copie en mode « ISO » au lieu de « DD » avec Rufus : recopiez en mode DD |

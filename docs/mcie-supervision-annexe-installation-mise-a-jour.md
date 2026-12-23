> **MCIE Supervision 1.0.0** · Annexe · 23 décembre 2026 · [PDF](pdf/mcie-supervision-annexe-installation-mise-a-jour.pdf) · [HTML](html/mcie-supervision-annexe-installation-mise-a-jour.html)

# Guide d'installation et de mise à jour

## 1. Ce qu'il faut

| | Minimum | Conseillé |
|---|---|---|
| Système | Debian 13 « trixie » 64 bits | installation minimale, sans bureau |
| Processeur | 1 cœur | 2 cœurs |
| Mémoire | 1 Go | 2 Go |
| Disque | 10 Go | 20 Go et plus selon les données |
| Réseau | une adresse IP fixe ou réservée | nom DNS pointant vers le serveur |

## 2. Trois façons d'installer

| Méthode | Fichier | Section |
|---|---|---|
| A — ISO sur une machine physique ou virtuelle | `mcie-supervision-1.0.0-debian-13-amd64-netinst.iso` (Releases) | 3 |
| B — zip sur une Debian 13 existante | `mcie-supervision-1.0.0-debian13.zip` (`telechargements/`) | 4 |
| C — depuis MCIE Server 2 | Centre logiciel › *Applications MCIE* | 5 |

## 3. Méthode A — ISO

1. Téléchargez l'ISO dans les **Releases** (https://github.com/mcie-project/mcie-supervision/releases) ou fabriquez-la (`sh fabriquer-iso-mcie-supervision.sh`).
2. Vérifiez-la : `sha256sum -c mcie-supervision-1.0.0-debian-13-amd64-netinst.iso.sha256`.
3. Copiez-la sur une clé USB (Rufus en mode **DD**, balenaEtcher, Ventoy) ou montez-la dans VMware.
4. Démarrez : l'installeur Debian pose ses questions (langue, clavier, réseau, disque) puis copie MCIE Supervision.
5. Au redémarrage, l'**assistant du premier démarrage** finit l'installation (guide « Mise en service »).

## 4. Méthode B — zip sur une Debian 13 existante

```
sudo apt-get install -y unzip
unzip mcie-supervision-1.0.0-debian13.zip && cd mcie-supervision-1.0.0
sudo sh install.sh --organisation "Martins & Cie"          # --demo : données d'exemple ; --port : autre port
```

Le mot de passe du compte `admin` est demandé à l'écran (ou lu par `--password-stdin`).

## 5. Méthode C — depuis MCIE Server 2

Portail MCIE Server › **Centre logiciel** › *Applications MCIE* › **MCIE Supervision** › *Installer*. Le mot de passe initial est affiché sur la page de l'application. En console : `sudo mcie-server --installer-modules mcie_supervision`.

## 6. Après l'installation

- Portail : `https://IP:10970`, compte `admin`.
- État : `sudo mcie-supervision-diagnostic`.
- Suite : guide « Mise en service » (double authentification, certificat, annuaire, sauvegardes).

## 7. Mettre à jour

| Situation | Commande |
|---|---|
| zip d'une nouvelle version | `unzip mcie-supervision-X.Y.Z-debian13.zip && cd mcie-supervision-X.Y.Z && sudo sh install.sh` |
| depuis le dépôt GitHub | `git clone https://github.com/mcie-project/mcie-supervision && cd mcie-supervision/mcie-supervision && sudo sh install.sh` |
| serveur MCIE Server 2 | page de l'application › *Mettre à jour*, ou automatiquement avec MCIE Server |

À chaque mise à jour, l'installeur **sauvegarde d'abord** puis garde la configuration, les comptes et les données.

## 8. Revenir en arrière

```
ls -1t /var/lib/mcie-supervision/sauvegardes/ | head        # la plus récente est celle d'avant la mise à jour
sudo mcie-supervision-restaurer /var/lib/mcie-supervision/sauvegardes/ARCHIVE
```

Puis réinstallez la version précédente avec son zip (`sudo sh install.sh`).

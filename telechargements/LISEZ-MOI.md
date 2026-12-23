# Téléchargements MCIE Supervision 1.0.0

> **MCIE Supervision pour Debian 13** « trixie ». Une **version pour Rocky Linux** est prévue prochainement.

| Fichier | Contenu | Installation |
|---|---|---|
| `mcie-supervision-1.0.0-debian13.zip` | MCIE Supervision avec ses guides PDF | `unzip … && cd mcie-supervision-1.0.0 && sudo sh install.sh` |
| `mcie-supervision-iso-kit-1.0.0-debian13.zip` | kit de création de l'ISO | `unzip … && bash mcie-supervision-iso-kit-1.0.0/iso/construire-iso.sh` |
| `fabriquer-iso-mcie-supervision.sh` | création de l'ISO en une commande (kit inclus) | `sh fabriquer-iso-mcie-supervision.sh` |
| `mcie-supervision-1.0.0-debian13-documentation-pdf-html.zip` | toute la documentation | ouvrir `html/index.html` ou les PDF |
| `mcie-supervision-1.0.0-debian13-guide-installation-mise-a-jour.zip` | guide d'installation et de mise à jour | PDF, HTML ou Markdown |

Vérifier : `sha256sum -c SHA256SUMS`. L'ISO elle-même est publiée dans les **Releases** du dépôt (voir `../iso/ISO-RELEASES.md`).

- `RELEASE-v1.0.0.md` : notes de version à coller dans la Release GitHub (fait automatiquement par le workflow).

# Où trouver et publier l'ISO

Une ISO (environ 800 Mo) dépasse la limite de 100 Mo par fichier de GitHub : elle n'est **pas** dans le dépôt, mais dans les **Releases** :
https://github.com/mcie-project/mcie-supervision/releases

## Comment elle y arrive

L'étiquette `v1.0.0`, envoyée par `publier/publier-github.bat` (ou `.sh`), lance le workflow `.github/workflows/iso.yml` :

1. **tout de suite** : la Release « MCIE Supervision v1.0.0 pour Debian 13 » est créée avec les fichiers de `telechargements/` (application, kit ISO, script `fabriquer-iso-mcie-supervision.sh`, documentation, `SHA256SUMS`) ;
2. **15 à 25 minutes plus tard** : `mcie-supervision-1.0.0-debian-13-amd64-netinst.iso` et son `.sha256` sont ajoutés à la même Release.

## L'ISO n'apparaît pas dans la Release

1. Ouvrez https://github.com/mcie-project/mcie-supervision/actions : le workflow **ISO** est-il encore en cours (rond jaune) ? Attendez la fin.
2. En rouge : ouvrez l'exécution, tâche **iso**, étape en échec ; l'étape « Journal de construction » affiche la fin du journal.
3. Relancez : **Actions › ISO › Run workflow**, branche `main`, case « publier » cochée. La Release est complétée sans repousser d'étiquette.
4. Aucune exécution dans *Actions* : l'étiquette n'est pas arrivée sur GitHub (le script de publication l'indique) ou les Actions sont désactivées (*Settings › Actions › General › Allow all actions*). Vérifiez aussi *Settings › Actions › General › Workflow permissions* : **Read and write permissions**.

L'ISO de chaque exécution est aussi gardée 30 jours en **artefact** (bas de la page de l'exécution), même sans Release.

Vérifier une ISO téléchargée : `sha256sum -c mcie-supervision-1.0.0-debian-13-amd64-netinst.iso.sha256`.

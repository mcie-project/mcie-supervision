# Contribuer à MCIE Supervision

- Signalez un problème dans les [Issues](https://github.com/mcie-project/mcie-supervision/issues) avec la version de Debian et le résultat de `sudo mcie-supervision-diagnostic`. Relisez-le avant : il contient votre nom de machine et vos adresses IP.
- Proposez une amélioration par une *pull request* : un sujet par demande, textes en français.
- Avant d'envoyer : `python3 tests/test_app.py` et `bash -n mcie-supervision/install.sh`.
- L'application doit rester sans dépendance externe (Python 3 standard uniquement) et sans appel à un site extérieur.
- `mcsocle/` est commun à plusieurs applications MCIE : une correction de ce dossier est à reporter dans les autres dépôts.

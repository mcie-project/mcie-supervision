#!/bin/sh
# publier-github.sh — dépose le dépôt MCIE Supervision dans le profil GitHub mcie-project, AVEC GIT SEULEMENT
# (même méthode que MCIE Mail et MCIE Server) — https://github.com/mcie-project/mcie-supervision
#
# Windows : double-cliquez sur publier-github.bat (il lance ce script avec le « Git Bash » installé avec Git).
# Linux   : sh publier-github.sh MCIE-Supervision-X.Y.Z-Debian13-depot-github-final.zip
#
#   sh publier-github.sh [ZIP]                  envoie le contenu du zip dans un nouveau commit + étiquette vX.Y.Z
#   sh publier-github.sh [ZIP] --depot c/nom    autre dépôt que mcie-project/mcie-supervision
#   sh publier-github.sh [ZIP] --branche nom    autre branche que main
#
# Prérequis : Git (rien d'autre). Le dépôt doit exister sur GitHub : https://github.com/new
#   (propriétaire mcie-project, nom mcie-supervision, Public, SANS README ni licence).
# Identification : Windows ouvre la connexion GitHub dans le navigateur (Git Credential Manager) ;
# sous Linux, git demande l'utilisateur et un jeton (« Personal access token ») — le script ne stocke rien.
# L'étiquette vX.Y.Z lance sur GitHub la construction de l'ISO, puis la Release est créée toute seule
# avec l'ISO et le dossier telechargements/ (onglet Actions › ISO, 15 à 25 minutes).
set -u

DEPOT=mcie-project/mcie-supervision; BRANCHE=main; ZIP=""
while [ $# -gt 0 ]; do
	case "$1" in
		--depot) shift; DEPOT="${1:-$DEPOT}" ;;
		--branche) shift; BRANCHE="${1:-main}" ;;
		-h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) ZIP="$1" ;;
	esac
	shift
done
URL=${MCIE_URL:-https://github.com/$DEPOT.git}
ICI=$(cd "$(dirname "$0")" && pwd)

stop() { echo; echo "ERREUR : $*"; echo; exit 1; }

# --- 0. le zip du dépôt (argument, sinon le plus récent à côté du script, dans le dossier parent ou le dossier courant)
if [ -z "$ZIP" ]; then
	ZIP=$(ls -t "$ICI"/MCIE-Supervision-*-depot-github-final.zip "$ICI"/../MCIE-Supervision-*-depot-github-final.zip ./MCIE-Supervision-*-depot-github-final.zip 2>/dev/null | head -n 1)
fi
[ -n "$ZIP" ] && [ -f "$ZIP" ] || stop "zip du dépôt introuvable. Mettez MCIE-Supervision-X.Y.Z-Debian13-depot-github-final.zip à côté de ce script, ou donnez son chemin."
ZIP="$(cd "$(dirname "$ZIP")" && pwd)/$(basename "$ZIP")"   # chemin absolu
command -v git >/dev/null 2>&1 || stop "git n'est pas installé (Windows : https://git-scm.com/download/win ; Debian : sudo apt install git)."
echo "== MCIE Supervision : publication sur GitHub ($DEPOT, branche $BRANCHE)"
echo "   Zip : $ZIP"

TRAVAIL=$(mktemp -d 2>/dev/null || echo "${TMPDIR:-/tmp}/mcie-publier-$$")
mkdir -p "$TRAVAIL/zip"
trap 'rm -rf "$TRAVAIL"' EXIT

# --- 1. décompression (unzip, sinon tar de Windows 10/11, sinon PowerShell)
echo "== 1. Décompression"
win() { cygpath -w "$1" 2>/dev/null || echo "$1"; }
OK=0
if command -v unzip >/dev/null 2>&1; then
	unzip -q "$ZIP" -d "$TRAVAIL/zip" && OK=1
fi
if [ "$OK" = 0 ] && [ -x /c/Windows/System32/tar.exe ]; then
	/c/Windows/System32/tar.exe -xf "$(win "$ZIP")" -C "$(win "$TRAVAIL/zip")" && OK=1
fi
if [ "$OK" = 0 ] && command -v powershell.exe >/dev/null 2>&1; then
	powershell.exe -NoProfile -Command "Expand-Archive -LiteralPath '$(win "$ZIP")' -DestinationPath '$(win "$TRAVAIL/zip")' -Force" && OK=1
fi
[ "$OK" = 1 ] || stop "décompression impossible de $ZIP (fichier complet ? essayez de l'ouvrir avec l'Explorateur Windows)."
SRC="$TRAVAIL/zip/mcie-supervision"
[ -d "$SRC" ] || SRC=$(find "$TRAVAIL/zip" -mindepth 1 -maxdepth 1 -type d | head -n 1)
[ -f "$SRC/README.md" ] && [ -f "$SRC/mcie-supervision/install.sh" ] || stop "le zip ne contient pas le dépôt MCIE Supervision (README.md ou mcie-supervision/install.sh absent)."
VERSION=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$SRC/mcie-supervision/install.sh" | head -n 1)
[ -n "$VERSION" ] || VERSION=$(basename "$ZIP" | sed -n 's/^MCIE-Supervision-\([0-9.]*\)-.*/\1/p')
TAG=v$VERSION
echo "   MCIE Supervision $VERSION pour Debian 13 (étiquette $TAG)"

# --- 2. le dépôt GitHub existe-t-il ? (la connexion GitHub peut s'ouvrir ici)
echo "== 2. Accès au dépôt $URL"
git ls-remote "$URL" >"$TRAVAIL/ls.txt" 2>"$TRAVAIL/ls.err"
if [ $? -ne 0 ]; then
	cat "$TRAVAIL/ls.err"
	stop "dépôt inaccessible. Vérifiez qu'il existe : https://github.com/$DEPOT
   (sinon créez-le sur https://github.com/new : propriétaire ${DEPOT%%/*}, nom ${DEPOT#*/}, Public, sans README)
   et que vous êtes connecté avec le compte ${DEPOT%%/*}."
fi

# --- 3. copie de travail : clone léger si le dépôt a déjà des commits, sinon dépôt neuf
echo "== 3. Préparation"
if grep -q "refs/heads/$BRANCHE\$" "$TRAVAIL/ls.txt"; then
	git clone -q --depth 1 --branch "$BRANCHE" "$URL" "$TRAVAIL/depot" || stop "clonage impossible."
	echo "   dépôt existant : l'historique est conservé"
else
	mkdir -p "$TRAVAIL/depot"
	git -C "$TRAVAIL/depot" init -q
	git -C "$TRAVAIL/depot" checkout -q -b "$BRANCHE"
	git -C "$TRAVAIL/depot" remote add origin "$URL"
	echo "   dépôt vide : premier envoi"
fi
cd "$TRAVAIL/depot" || exit 1
git config core.autocrlf false          # garder les fins de ligne Linux des scripts .sh
git config core.longpaths true
git config core.quotepath false
git config push.negotiate false
git config http.postBuffer 524288000
git config user.name >/dev/null 2>&1 || git config user.name "${DEPOT%%/*}"
git config user.email >/dev/null 2>&1 || git config user.email "${DEPOT%%/*}@users.noreply.github.com"

# --- 4. remplacement des fichiers par ceux du zip
echo "== 4. Mise à jour des fichiers"
find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -R "$SRC"/. . || stop "copie des fichiers impossible."
find . -path ./.git -prune -o -type f -size +95M -print | while read -r f; do
	echo "   trop gros pour GitHub (> 95 Mo), non envoyé : $f"; rm -f "$f"
done
git add -A
# scripts Linux exécutables, même envoyés depuis Windows
git ls-files -z '*.sh' | xargs -0 -r git update-index --chmod=+x
if git diff --cached --quiet 2>/dev/null; then
	echo "   aucun changement par rapport à GitHub."
else
	git commit -q -m "MCIE Supervision $VERSION pour Debian 13" || stop "commit impossible."
	echo "   commit : $(git log -1 --format='%h %s')"
fi
git tag -f "$TAG" >/dev/null

# --- 5. envoi
echo "== 5. Envoi vers GitHub"
git push -u origin "$BRANCHE" || stop "envoi refusé : vérifiez l'identification (compte ${DEPOT%%/*}) et vos droits sur $DEPOT."
git push -f origin "refs/tags/$TAG" && echo "   étiquette $TAG envoyée : Release créée et construction de l'ISO lancée" || stop "étiquette $TAG refusée : sans elle, pas de Release ni d'ISO (voir le message ci-dessus)."

echo
echo "Terminé : https://github.com/$DEPOT"
echo "ISO et Release : https://github.com/$DEPOT/actions  (15 à 25 minutes),"
echo "   puis https://github.com/$DEPOT/releases/tag/$TAG — ISO, applications, documentation, SHA256SUMS."

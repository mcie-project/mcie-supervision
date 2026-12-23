#!/usr/bin/env bash
# ============================================================================
#  MCIE Supervision — documentation (Markdown, HTML, PDF, texte) et dossier telechargements/, comme MCIE Mail :
#  application, kit ISO, script de création de l'ISO, documentation, guide d'installation, SHA256SUMS.
#
#  bash docs/outils/construire-telechargements.sh
#  Dépendances : zip, python3-markdown, python3-pil, et pour le PDF : pip install weasyprint
# ============================================================================
[ -n "${BASH_VERSION:-}" ] || exec bash "$0" "$@"
set -euo pipefail
export LC_ALL=C.UTF-8 LANG=C.UTF-8
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
APP="mcie-supervision"
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$ROOT/$APP/install.sh")"
T="$ROOT/telechargements"
cd "$ROOT"

echo "==> Documentation (guides, manuels, annexe, guide complet, rapport de projet)"
if python3 -c "import weasyprint" 2>/dev/null; then python3 docs/outils/construire.py; else
  echo "    (weasyprint absent : PDF non régénérés — pip install weasyprint)"; python3 docs/outils/construire.py --sans-pdf; fi

echo "==> Téléchargements"
mkdir -p "$T"
find "$T" -maxdepth 1 \( -name '*.zip' -o -name 'fabriquer-iso-*.sh' -o -name 'RELEASE-v*.md' \) -delete
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

# 1. l'application prête à installer sur une Debian 13 existante, avec ses guides PDF
A="$W/$APP-$VERSION"; mkdir -p "$A/guides"
cp -a "$APP/." "$A/"; cp LICENSE CHANGELOG.md "$A/"; cp docs/pdf/*.pdf "$A/guides/" 2>/dev/null || true
find "$A" -name '__pycache__' -prune -exec rm -rf {} +
(cd "$W" && zip -qr -X "$T/$APP-$VERSION-debian13.zip" "$APP-$VERSION")

# 2. toute la documentation
D="$W/$APP-$VERSION-documentation"; mkdir -p "$D/md"
cp -a docs/html docs/pdf docs/txt docs/images "$D/"; cp docs/$APP-*.md "$D/md/"; cp -a docs/images "$D/md/"
(cd "$W" && zip -qr -X "$T/$APP-$VERSION-debian13-documentation-pdf-html.zip" "$(basename "$D")")

# 3. le guide d'installation et de mise à jour seul
G="$W/$APP-$VERSION-guide-installation-mise-a-jour"; mkdir -p "$G"
cp "docs/pdf/$APP-annexe-installation-mise-a-jour.pdf" "docs/html/$APP-annexe-installation-mise-a-jour.html" "docs/$APP-annexe-installation-mise-a-jour.md" "$G/"
(cd "$W" && zip -qr -X "$T/$APP-$VERSION-debian13-guide-installation-mise-a-jour.zip" "$(basename "$G")")

# 4. le kit ISO, et le même kit dans un script autonome
K="$W/$APP-iso-kit-$VERSION"; mkdir -p "$K"
cp -a iso docs "$APP" README.md LICENSE "$K/"
rm -f "$K/iso/reponses.cfg"
find "$K" -name '__pycache__' -prune -exec rm -rf {} +
(cd "$W" && zip -qr -X "$T/$APP-iso-kit-$VERSION-debian13.zip" "$(basename "$K")")
{
  echo '#!/bin/sh'
  echo "# fabriquer-iso-$APP.sh — fabrique l'ISO MCIE Supervision $VERSION sans cloner le dépôt (le kit est inclus dans ce fichier)."
  echo "#   sh fabriquer-iso-$APP.sh [debian-13.X.0-amd64-netinst.iso]      (sans argument : télécharge la dernière netinst Debian 13)"
  echo "#   Dépendances : sudo apt-get install xorriso cpio gzip curl      Résultat : dist/$APP-$VERSION-debian-13-amd64-netinst.iso"
  echo 'set -e'
  echo 'D=$(mktemp -d); trap '"'"'rm -rf "$D"'"'"' EXIT'
  echo 'sed '"'"'1,/^__KIT__$/d'"'"' "$0" | base64 -d | tar -xzf - -C "$D"'
  echo 'ISO="${1:-}"; [ -n "$ISO" ] && ISO="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"'
  echo "OUT=\"\${OUT:-\$(pwd)/dist}\" bash \"\$D/$(basename "$K")/iso/construire-iso.sh\" \${ISO:+\"\$ISO\"}"
  echo 'exit 0'
  echo '__KIT__'
  (cd "$W" && tar -czf - "$(basename "$K")") | base64
} > "$T/fabriquer-iso-$APP.sh"
chmod 755 "$T/fabriquer-iso-$APP.sh"

cp "RELEASE-v$VERSION.md" "$T/" 2>/dev/null || true
(cd "$T" && sha256sum ./*.zip ./*.sh | sed 's#  \./#  #' > SHA256SUMS)
ls -lh "$T"

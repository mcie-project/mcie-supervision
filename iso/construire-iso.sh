#!/usr/bin/env bash
# ============================================================================
#  MCIE Supervision — construction de l'ISO Debian 13 (net install + la solution)
#
#  bash iso/construire-iso.sh debian-13.X.0-amd64-netinst.iso
#  bash iso/construire-iso.sh                  (télécharge et vérifie la dernière netinst Debian 13)
#
#  Dépendances (Debian / Ubuntu / WSL) : sudo apt-get install xorriso cpio gzip curl
#  Résultat : dist/mcie-supervision-<version>-debian-13-amd64-netinst.iso + .sha256 + .log
#  Démarrage BIOS (isolinux) et UEFI (GRUB), copie sur clé USB comme l'ISO officielle
#  (Rufus en mode « DD », balenaEtcher, Ventoy, ou « dd if=… of=/dev/sdX bs=4M »).
# ============================================================================
[ -n "${BASH_VERSION:-}" ] || exec bash "$0" "$@"
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="mcie-supervision"
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$ROOT/$APP/install.sh")"
OUT="${OUT:-$ROOT/dist}"
CACHE="${CACHE:-$ROOT/.cache}"
MIRROR="${MIRROR:-https://cdimage.debian.org/debian-cd/current/amd64/iso-cd}"
NAME="$APP-${VERSION}-debian-13-amd64-netinst"
VOLID="MCIE_SUPERV_13"

for b in xorriso cpio gzip md5sum sha256sum; do
  command -v "$b" >/dev/null || { echo "Commande manquante : $b (sudo apt-get install xorriso cpio gzip curl)"; exit 1; }
done
mkdir -p "$OUT" "$CACHE"

# ---------------------------------------------------------------- ISO Debian de base
ORIG="${1:-}"
if [[ -z "$ORIG" ]]; then
  command -v curl >/dev/null || { echo "curl est nécessaire pour télécharger l'ISO Debian"; exit 1; }
  echo "==> Recherche de la dernière netinst Debian 13 sur $MIRROR"
  curl -fsSL "$MIRROR/SHA256SUMS" -o "$CACHE/SHA256SUMS"
  ISO_FILE=$(awk '/debian-13\.[0-9.]+-amd64-netinst\.iso$/{print $2}' "$CACHE/SHA256SUMS" | tail -1)
  [[ -n "$ISO_FILE" ]] || { echo "Aucune netinst Debian 13 trouvée sur le miroir."; exit 1; }
  ORIG="$CACHE/$ISO_FILE"
  if [[ ! -f "$ORIG" ]] || ! (cd "$CACHE" && grep " $ISO_FILE\$" SHA256SUMS | sha256sum -c --quiet - 2>/dev/null); then
    echo "==> Téléchargement de $ISO_FILE"
    curl -fL --retry 3 -sS "$MIRROR/$ISO_FILE" -o "$ORIG"
    (cd "$CACHE" && grep " $ISO_FILE\$" SHA256SUMS | sha256sum -c -)
  fi
fi
[[ -f "$ORIG" ]] || { echo "ISO introuvable : $ORIG"; exit 1; }
ORIG="$(cd "$(dirname "$ORIG")" && pwd)/$(basename "$ORIG")"
echo "==> ISO de base : $ORIG"

TRAV=$(mktemp -d)
trap 'chmod -R u+w "$TRAV" 2>/dev/null; rm -rf "$TRAV"' EXIT
ISO="$TRAV/iso"
JOURNAL="$OUT/$NAME.iso.log"
: > "$JOURNAL"

echo "==> Extraction"
xorriso -osirrox on -indev "$ORIG" -extract / "$ISO" >>"$JOURNAL" 2>&1
chmod -R u+w "$ISO"

# ---------------------------------------------------------------- contenu de la solution (/cdrom/mcie)
echo "==> Ajout de MCIE Supervision $VERSION"
P="$ISO/mcie"
mkdir -p "$P/iso"
cp -a "$ROOT/$APP/." "$P/"
cp -a "$ROOT/docs" "$P/"
cp -a "$ROOT/README.md" "$ROOT/LICENSE" "$P/" 2>/dev/null || true
cp "$ROOT/iso/mcie/premier-demarrage.sh" "$ROOT/iso/mcie/mcie-premier-demarrage.service" "$P/iso/"
chmod 755 "$P/install.sh" "$P/iso/premier-demarrage.sh"
if [ -f "$ROOT/iso/reponses.cfg" ]; then cp "$ROOT/iso/reponses.cfg" "$P/iso/"; chmod 600 "$P/iso/reponses.cfg"; echo "    installation sans questions : iso/reponses.cfg inclus"; fi
find "$P" -name '__pycache__' -prune -exec rm -rf {} + 2>/dev/null || true
cp "$ROOT/docs/mcie-supervision-00-de-a-a-z.md" "$ISO/LISEZ-MOI-MCIE-SUPERVISION.md"

# ---------------------------------------------------------------- préconfiguration dans les initrd
echo "==> Préconfiguration de l'installeur"
ADD="$TRAV/initrd-add"
mkdir -p "$ADD/mcie-di"
cp "$ROOT/iso/preseed.cfg" "$ADD/preseed.cfg"
cp "$ROOT/iso/mcie/questions.sh" "$ROOT/iso/mcie/mcie.templates" "$ADD/mcie-di/"
chmod 755 "$ADD/mcie-di/questions.sh"
n=0
while IFS= read -r -d '' rd; do
  (cd "$ADD" && find . | cpio -H newc -o --quiet | gzip -9) >> "$rd"
  n=$((n+1))
done < <(find "$ISO/install.amd" -name 'initrd.gz' -print0)
[[ $n -gt 0 ]] || { echo "Aucun initrd trouvé dans install.amd/"; exit 1; }
echo "    $n initrd modifié(s)"

# ---------------------------------------------------------------- habillage des menus de démarrage
echo "==> Habillage (menus BIOS et UEFI)"
while IFS= read -r -d '' s; do
  cp "$ROOT/iso/mcie/theme/splash-640x480.png" "$s"
done < <(find "$ISO" -name 'splash.png' -print0)
if [[ -d "$ISO/isolinux" ]]; then
  sed -i 's/^menu title .*/menu title MCIE Supervision - Debian 13/' "$ISO"/isolinux/*.cfg || true
  sed -i -E 's/menu label \^Graphical install$/menu label ^Installer MCIE Supervision (graphique)/;
             s/menu label \^Install$/menu label ^Installer MCIE Supervision (texte)/' "$ISO"/isolinux/*.cfg || true
  if [[ -f "$ISO/isolinux/stdmenu.cfg" ]]; then
    sed -i -E 's/^menu color sel .*/menu color sel * #ffffffff #ff1f6bff none/;
               s/^menu color title .*/menu color title * #ff00d4ff #00000000 none/' "$ISO/isolinux/stdmenu.cfg" || true
  fi
fi
if [[ -f "$ISO/boot/grub/grub.cfg" ]]; then
  sed -i -E "s/menuentry --hotkey=g 'Graphical install'/menuentry --hotkey=g 'Installer MCIE Supervision (graphique)'/;
             s/menuentry --hotkey=i 'Install'/menuentry --hotkey=i 'Installer MCIE Supervision (texte)'/" "$ISO/boot/grub/grub.cfg"
  for th in "$ISO"/boot/grub/theme/*; do
    if [[ -f "$th" ]]; then sed -i -E 's/^title-text: .*/title-text: "MCIE Supervision - Debian 13"/' "$th"; fi
  done
fi
if [[ -f "$ISO/.disk/info" ]]; then
  printf '%s' "MCIE Supervision $VERSION ($(cat "$ISO/.disk/info"))" > "$ISO/.disk/info.new" && mv "$ISO/.disk/info.new" "$ISO/.disk/info"
fi

echo "==> Sommes de contrôle"
if [[ -f "$ISO/md5sum.txt" ]]; then
  (cd "$ISO" && find . -type f ! -name md5sum.txt ! -path './isolinux/*' ! -path './boot/*' -print0 | sort -z | xargs -0 md5sum > md5sum.txt)
fi

# ---------------------------------------------------------------- assemblage de l'ISO (3 méthodes)
# On essaie, dans l'ordre, trois façons de reconstruire une ISO amorçable BIOS + UEFI + clé USB,
# et on garde la première qui donne bien 2 images de démarrage El Torito (comme MCIE Mail).
SORTIE="$OUT/$NAME.iso"
rm -f "$ISO/isolinux/boot.cat" "$ISO/boot.catalog" 2>/dev/null || true

# shellcheck disable=SC2120
methode_mkisofs() {   # 1. options d'amorçage relues dans l'ISO d'origine
  local opts
  opts=$(xorriso -indev "$ORIG" -report_el_torito as_mkisofs 2>>"$JOURNAL" | tr '\n' ' ') || return 1
  [[ -n "$opts" ]] || return 1
  echo "$opts" >>"$JOURNAL"
  eval "set -- $opts"
  local args=() skip=0
  for a in "$@"; do
    if [[ $skip -eq 1 ]]; then skip=0; continue; fi
    case "$a" in -V|-volid) skip=1; continue ;; esac   # on impose notre nom de volume
    args+=("$a")
  done
  xorriso -as mkisofs -r -J -joliet-long -V "$VOLID" -o "$SORTIE" "${args[@]}" "$ISO" >>"$JOURNAL" 2>&1
}

methode_classique() {   # 2. recette Debian : MBR isohybrid de l'ISO d'origine + efi.img
  dd if="$ORIG" of="$TRAV/isohdpfx.bin" bs=432 count=1 2>>"$JOURNAL" || return 1
  local efi=""
  for e in boot/grub/efi.img efi.img; do [[ -f "$ISO/$e" ]] && { efi="$e"; break; }; done
  [[ -n "$efi" && -f "$ISO/isolinux/isolinux.bin" ]] || return 1
  xorriso -as mkisofs -r -J -joliet-long -V "$VOLID" -o "$SORTIE" \
    -isohybrid-mbr "$TRAV/isohdpfx.bin" \
    -c isolinux/boot.cat -b isolinux/isolinux.bin -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot -e "$efi" -no-emul-boot -isohybrid-gpt-basdat \
    "$ISO" >>"$JOURNAL" 2>&1
}

methode_replay() {   # 3. reprise des réglages de l'ISO d'origine, en ne remplaçant que les fichiers modifiés
  local maps=(-map "$ISO/install.amd" /install.amd -map "$ISO/mcie" /mcie -map "$ISO/LISEZ-MOI-MCIE-SUPERVISION.md" /LISEZ-MOI-MCIE-SUPERVISION.md)
  local f rel
  while IFS= read -r -d '' f; do
    rel="${f#"$ISO"}"
    case "$rel" in /isolinux/isolinux.bin|/isolinux/boot.cat|/boot/grub/efi.img) continue ;; esac
    maps+=(-map "$f" "$rel")
  done < <(find "$ISO/isolinux" "$ISO/boot/grub" "$ISO/.disk" "$ISO/md5sum.txt" -maxdepth 2 -type f \( -name '*.cfg' -o -name '*.png' -o -name 'info' -o -name 'md5sum.txt' -o -path '*/theme/*' \) -print0 2>/dev/null)
  xorriso -indev "$ORIG" -outdev "$SORTIE" -volid "$VOLID" "${maps[@]}" -boot_image any replay >>"$JOURNAL" 2>&1
}

amorcable() {
  [[ -s "$SORTIE" ]] && [[ "$(xorriso -indev "$SORTIE" -report_el_torito plain 2>/dev/null | grep -c 'El Torito boot img')" -ge 2 ]]
}

echo "==> Construction de $NAME.iso"
OK=0
for m in ${MCIE_METHODES:-1 2 3}; do
  rm -f "$SORTIE"
  case $m in
    1) NOM="options relues dans l'ISO d'origine"; methode_mkisofs || true ;;
    2) NOM="recette classique (MBR isohybrid + efi.img)"; methode_classique || true ;;
    3) NOM="reprise -boot_image any replay"; methode_replay || true ;;
  esac
  if amorcable; then echo "    méthode $m : $NOM — OK"; OK=1; break; fi
  echo "    méthode $m : $NOM — échec (détails : $JOURNAL)"
done
if [[ $OK -ne 1 ]]; then
  echo "Échec de la création de l'ISO. Dernières lignes du journal :"
  tail -n 25 "$JOURNAL"
  exit 1
fi
{ echo "----- xorriso : $(xorriso -version 2>/dev/null | head -n 1)"
  echo "----- amorçage de l'ISO produite :"
  xorriso -indev "$SORTIE" -report_el_torito plain 2>/dev/null | grep -E 'El Torito|System area' || true; } >>"$JOURNAL"

(cd "$OUT" && sha256sum "$NAME.iso" > "$NAME.iso.sha256")
echo
echo "ISO prête : $SORTIE ($(du -h "$SORTIE" | cut -f1))"
echo "SHA256    : $(cut -d' ' -f1 "$OUT/$NAME.iso.sha256")"
echo "Clé USB   : Rufus (mode DD) ou  sudo dd if=$SORTIE of=/dev/sdX bs=4M status=progress oflag=sync"

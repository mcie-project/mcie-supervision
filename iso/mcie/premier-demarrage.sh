#!/usr/bin/env bash
# ============================================================================
#  MCIE Supervision — assistant du premier démarrage (console tty1)
#  Vérifie le clavier et le réseau, demande le nom de l'organisation et le mot de passe, puis installe le portail.
# ============================================================================
set -uo pipefail
export NEWT_COLORS='root=,black window=,black border=cyan,black title=cyan,black textbox=white,black button=white,blue actbutton=white,blue entry=white,black checkbox=white,black actlistbox=white,blue listbox=white,black'
export TERM=linux
SRC=/opt/mcie-supervision-installer
LOG=/var/log/mcie-supervision-install.log
T="MCIE Supervision"
W=74

chvt 1 2>/dev/null || true
clear

# --- Installation sans questions : iso/reponses.cfg copié dans l'ISO (voir iso/reponses.cfg.exemple)
if [[ -f $SRC/iso/reponses.cfg ]]; then
  ORGANISATION=""; MOT_DE_PASSE=""; DONNEES_EXEMPLE="non"
  # shellcheck disable=SC1091
  . "$SRC/iso/reponses.cfg"
  if [[ ${#MOT_DE_PASSE} -ge 12 ]]; then
    OPT=(); [[ $DONNEES_EXEMPLE == oui ]] && OPT=(--demo)
    echo "Installation sans questions ($SRC/iso/reponses.cfg)" | tee -a "$LOG"
    printf '%s\n' "$MOT_DE_PASSE" | "$SRC/install.sh" ${ORGANISATION:+--organisation "$ORGANISATION"} "${OPT[@]}" --password-stdin --yes >>"$LOG" 2>&1
    rc=$?
    shred -u "$SRC/iso/reponses.cfg" 2>/dev/null || rm -f "$SRC/iso/reponses.cfg"
    unset MOT_DE_PASSE
    if [[ $rc -eq 0 ]]; then systemctl disable mcie-premier-demarrage.service >/dev/null 2>&1; exit 0; fi
    echo "Installation sans questions en échec (code $rc) : l'assistant continue." | tee -a "$LOG"
  else
    echo "reponses.cfg ignoré : MOT_DE_PASSE absent ou trop court (12 caractères minimum)." | tee -a "$LOG"
  fi
fi

# --- Clavier : le même que pendant l'installation (AZERTY français par défaut)
kbd_apply() { setupcon --force --save >/dev/null 2>&1 || setupcon >/dev/null 2>&1 || true; }
kbd_name() {
  local l v
  l=$(sed -n 's/^XKBLAYOUT="\{0,1\}\([^"]*\)"\{0,1\}/\1/p' /etc/default/keyboard 2>/dev/null | head -n1)
  v=$(sed -n 's/^XKBVARIANT="\{0,1\}\([^"]*\)"\{0,1\}/\1/p' /etc/default/keyboard 2>/dev/null | head -n1)
  case "$l" in
    fr) case "$v" in bepo*) echo "Français BÉPO";; "") echo "Français (AZERTY)";; *) echo "Français (AZERTY, $v)";; esac ;;
    be) echo "Belge (AZERTY)";; ch) [[ $v == fr* ]] && echo "Suisse romande (QWERTZ)" || echo "Suisse (QWERTZ)";;
    ca) echo "Canadien français";; us) echo "Anglais US (QWERTY)";; gb) echo "Anglais UK (QWERTY)";;
    de) echo "Allemand (QWERTZ)";; es) echo "Espagnol";; pt) echo "Portugais";; "") echo "non défini";;
    *) echo "$l${v:+ ($v)}";;
  esac
}
kbd_apply
while true; do
  KB=$(kbd_name)
  CH=$(whiptail --title "$T" --nocancel --default-item ok --menu \
"Clavier utilisé par ce serveur : $KB

C'est la disposition choisie pendant l'installation. Elle sert pour
les mots de passe qui vont être demandés : vérifiez qu'elle correspond
au clavier branché sur l'ordinateur (en France : AZERTY).

Test : tapez « azerty » ci-dessous avec l'option Tester." 19 $W 3 \
      ok "Le clavier est correct, continuer" \
      test "Tester le clavier" \
      change "Changer de disposition de clavier" 3>&1 1>&2 2>&3) || CH=ok
  case "$CH" in
    test) TXT=$(whiptail --title "$T" --inputbox "Tapez quelques lettres et chiffres (ex. : azerty 1234) :" 10 $W 3>&1 1>&2 2>&3) || true
          whiptail --title "$T" --msgbox "Vous avez tapé : ${TXT:-(rien)}\n\nSi le texte ne correspond pas aux touches pressées, choisissez « Changer de disposition »." 11 $W ;;
    change) clear; dpkg-reconfigure -f dialog keyboard-configuration </dev/tty1 >/dev/tty1 2>&1 || true
            kbd_apply ;;
    *) break ;;
  esac
done
msg() { whiptail --title "$T" --msgbox "$1" "${2:-20}" $W; }

msg "Bienvenue !

Debian 13 est installé. Cet assistant va maintenant :

  1. vérifier le réseau et la connexion Internet ;
  2. demander le nom de votre organisation ;
  3. définir le mot de passe de l'administrateur ;
  4. installer le portail MCIE Supervision (2 à 3 minutes).

Ne débranchez pas la machine pendant l'installation." 16

# --- Réseau : adresse fixe saisie à la main pendant l'installation (pas de DHCP)
net_iface() { ip -o -4 route show default 2>/dev/null | awk '{print $5; exit}'; }
net_iface_any() { local i; i=$(net_iface); [[ -n "$i" ]] && { echo "$i"; return; }
  ip -o link show 2>/dev/null | awk -F': ' '$2!="lo"{print $2; exit}' | cut -d@ -f1; }
net_show() {
  local i a g d
  i=$(net_iface_any); a=$(ip -o -4 addr show dev "$i" 2>/dev/null | awk '{print $4; exit}')
  g=$(ip -o -4 route show default 2>/dev/null | awk '{print $3; exit}')
  d=$(awk '/^nameserver/{printf "%s ", $2}' /etc/resolv.conf 2>/dev/null)
  printf 'Carte réseau : %s\nAdresse IP   : %s\nPasserelle   : %s\nDNS          : %s' "${i:-?}" "${a:-aucune}" "${g:-aucune}" "${d:-aucun}"
}
ip_ok() { [[ "$1" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || return 1
  local o; for o in "${BASH_REMATCH[@]:1}"; do (( o <= 255 )) || return 1; done; }
net_edit() {
  local i a g d cidr ip pfx
  i=$(net_iface_any)
  a=$(ip -o -4 addr show dev "$i" 2>/dev/null | awk '{print $4; exit}')
  g=$(ip -o -4 route show default 2>/dev/null | awk '{print $3; exit}')
  d=$(awk '/^nameserver/{printf "%s ", $2}' /etc/resolv.conf 2>/dev/null); d=${d% }
  while true; do
    cidr=$(whiptail --title "$T" --inputbox "Adresse IP fixe du serveur, avec le masque en notation /xx\n(ex. : 192.168.0.20/24 pour le masque 255.255.255.0) :\n\nChoisissez une adresse hors de la plage DHCP de votre routeur." 13 $W "${a:-192.168.0.20/24}" 3>&1 1>&2 2>&3) || return 1
    ip=${cidr%/*}; pfx=${cidr#*/}; [[ "$cidr" == */* ]] || pfx=24
    if ip_ok "$ip" && [[ "$pfx" =~ ^[0-9]+$ ]] && (( pfx >= 8 && pfx <= 30 )); then break; fi
    msg "Adresse invalide. Exemple : 192.168.0.20/24" 8
  done
  while true; do
    g=$(whiptail --title "$T" --inputbox "Passerelle (adresse de votre box ou de votre routeur) :" 10 $W "${g:-192.168.0.254}" 3>&1 1>&2 2>&3) || return 1
    ip_ok "$g" && break; msg "Adresse de passerelle invalide." 8
  done
  while true; do
    d=$(whiptail --title "$T" --inputbox "Serveur(s) DNS, séparés par des espaces\n(ex. : l'adresse de la box, ou 1.1.1.1 9.9.9.9) :" 11 $W "${d:-$g 1.1.1.1}" 3>&1 1>&2 2>&3) || return 1
    local okd=1 x; for x in $d; do ip_ok "$x" || okd=0; done
    [[ -n "$d" && $okd == 1 ]] && break; msg "Adresse DNS invalide." 8
  done
  [[ -f /etc/network/interfaces ]] && cp -a /etc/network/interfaces "/etc/network/interfaces.mcie-$(date +%Y%m%d-%H%M%S)"
  cat > /etc/network/interfaces <<NETEOF
# Réseau configuré par l'assistant MCIE (adresse fixe)
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback

auto $i
iface $i inet static
	address $ip/$pfx
	gateway $g
NETEOF
  : > /etc/resolv.conf; for x in $d; do echo "nameserver $x" >> /etc/resolv.conf; done
  ip addr flush dev "$i" 2>/dev/null; ifdown "$i" >/dev/null 2>&1; ifup "$i" >/dev/null 2>&1 || systemctl restart networking >/dev/null 2>&1
  sleep 2
  msg "Nouvelle configuration réseau :\n\n$(net_show)" 12
}
while true; do
  if whiptail --title "$T" --yes-button "C'est correct" --no-button "Modifier" --yesno \
"Configuration réseau saisie pendant l'installation (adresse fixe) :

$(net_show)

Le serveur garde toujours cette adresse : c'est elle que les
utilisateurs vont utiliser." 17 $W; then
    break
  fi
  net_edit || true
done

until getent hosts deb.debian.org >/dev/null 2>&1; do
  CH=$(whiptail --title "$T" --nocancel --menu "Pas de connexion Internet.\n\n$(net_show)\n\nVérifiez le câble, l'adresse IP, la passerelle et le DNS." 20 $W 3 \
      retry "Réessayer" \
      edit "Modifier la configuration réseau" \
      later "Plus tard (l'assistant se relancera au prochain démarrage)" 3>&1 1>&2 2>&3) || CH=retry
  case "$CH" in
    edit) net_edit || true ;;
    later) clear; echo "Relancez l'assistant à tout moment : sudo $SRC/iso/premier-demarrage.sh"; exit 0 ;;
  esac
  sleep 3
done

ORG=$(whiptail --title "$T" --nocancel --inputbox "Nom de votre organisation (affiché dans le portail et les courriels) :" 10 $W "Martins & Cie" 3>&1 1>&2 2>&3) || ORG=""
DEMO=()
if whiptail --title "$T" --defaultno --yesno \
"Ajouter des données d'exemple ?

Données et utilisateurs fictifs, utiles pour découvrir
l'application ou pour des travaux pratiques.

Pour un serveur de production, répondez Non." 13 $W; then DEMO=(--demo); fi

while true; do
  PW1=$(whiptail --title "$T" --passwordbox "Mot de passe du portail (utilisateur « admin », 12 caractères minimum) :" 10 $W 3>&1 1>&2 2>&3) || continue
  PW2=$(whiptail --title "$T" --passwordbox "Confirmez le mot de passe :" 10 $W 3>&1 1>&2 2>&3) || continue
  [[ "$PW1" == "$PW2" && ${#PW1} -ge 12 && "${PW1,,}" != *admin* ]] && break
  msg "Les mots de passe sont différents, trop courts (12 caractères minimum) ou contiennent « admin »." 9
done

clear
echo -e "\e[1;36m  MCIE Supervision — installation du portail\e[0m"
echo "  Journal complet : $LOG"
echo
printf '%s\n' "$PW1" | "$SRC/install.sh" ${ORG:+--organisation "$ORG"} "${DEMO[@]}" --password-stdin --yes 2>&1 | tee -a "$LOG"
CODE=${PIPESTATUS[1]}
unset PW1 PW2
if [[ $CODE -eq 0 ]]; then
  IP=$(hostname -I | awk '{print $1}')
  cat > /etc/issue <<EOF

  \e[1;36mMCIE Supervision\e[0m — Debian 13 (\l)
  Portail : \e[1mhttps://$IP:10970\e[0m   (utilisateur : admin)

EOF
  touch /etc/mcie-supervision/firstboot.done
  systemctl disable mcie-premier-demarrage.service >/dev/null 2>&1
  msg "Installation terminée !

Portail web :  https://$IP:10970
Utilisateur :  admin  (mot de passe choisi à l'instant)

Le navigateur affiche un avertissement la première fois : le
certificat a été créé sur ce serveur. Le guide explique comment le
remplacer par un certificat Let's Encrypt.

Diagnostic : sudo mcie-supervision-diagnostic" 18
else
  msg "L'installation n'a pas pu se terminer.

Consultez le journal : $LOG

Pour réessayer :
  - redémarrez la machine (l'assistant se relancera), ou
  - lancez : sudo $SRC/iso/premier-demarrage.sh" 14
fi
clear
exit 0

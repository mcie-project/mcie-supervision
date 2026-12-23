#!/bin/sh
# MCIE Supervision — écrans d'information de l'installeur Debian.
# Lancé par partman/early_command (avant le partitionnement).
. /usr/share/debconf/confmodule
debconf-loadtemplate mcie /mcie-di/mcie.templates

RAMHAVE=$(awk '/MemTotal/{printf "%.1f", $2/1048576}' /proc/meminfo)
CPUS=$(grep -c ^processor /proc/cpuinfo)
VERDICT=$(awk -v r="$RAMHAVE" 'BEGIN{ if (r>=1.8) print "=> OK : cette machine convient."; else if (r>=0.9) print "=> OK pour une petite équipe (2 Go conseillés)."; else print "=> ATTENTION : mémoire très juste (1 Go minimum pour installer Debian)." }')
for v in RAMHAVE CPUS VERDICT; do eval "db_subst mcie/welcome $v \"\$$v\""; done
db_fset mcie/welcome seen false
db_input critical mcie/welcome || true
db_go || true
exit 0

#!/bin/bash
# Entschluesselt die Sicherung in einen NEUEN Ordner (ueberschreibt nichts). Aufruf: wiederherstellen.sh [Zielordner] [Schluesseldatei]
# Schluessel: ~/.config/sops/age/keys.txt (Betriebsschluessel) oder die Notfallschluessel-Datei aus dem Tresor (Papier/QR).
set -euo pipefail
export PATH="$PATH:/home/support/.local/c2c-tools/bin"
umask 077
R=$(dirname "$(readlink -f "$0")")
Z=${1:-/home/support/wiederherstellung-$(date +%Y%m%d-%H%M%S)}
K=${2:-/home/support/.config/sops/age/keys.txt}
[ -r "$K" ] || { echo "Schluesseldatei $K fehlt"; exit 2; }
[ ! -e "$Z" ] || { echo "Ziel $Z existiert schon"; exit 2; }
mkdir -p "$Z/git"
age -d -i "$K" "$R/aktuell/text.tar.xz.age" | xz -dc | tar -x -C "$Z" --no-same-owner
for b in "$R"/aktuell/*.bundle.age; do [ -f "$b" ] && age -d -i "$K" -o "$Z/git/$(basename "${b%.age}")" "$b"; done
if [ -f "$R/aktuell/recherche-protokollkopie.tar.age" ]; then
  mkdir -p "$Z/recherche-protokollkopie"
  age -d -i "$K" "$R/aktuell/recherche-protokollkopie.tar.age" | tar -x -C "$Z/recherche-protokollkopie" --no-same-owner
  echo "Recherche-Protokollkopie: $Z/recherche-protokollkopie (jede Zeile mit dem Monatsschluessel verschluesselt; die Schluessel liegen NICHT hier, sondern in der Schluesselkopie ~/.config/c2c-recherche-schluessel-kopie bzw. am C2CZero-Host)"
fi
echo "Wiederhergestellt nach $Z (Stand: $(cat "$R/aktuell/STAND.txt"))"
echo "Inhalt: Z/home/support/... = Texte; Z/patches = nicht eingecheckte Aenderungen; Z/git/*.bundle = Git-Staende (git clone <bundle> <ordner>)."
echo "Einspielen: siehe ANLEITUNG.md (Abschnitt 4). Dateien werden NICHT automatisch an die Originalorte kopiert."

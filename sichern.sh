#!/bin/bash
# Sichert Texte, Memory, Skills, Doku und lokale Git-Staende verschluesselt (age) in dieses Repo. Aufruf: sichern.sh [--push]
set -euo pipefail
export PATH="$PATH:/home/support/.local/c2c-tools/bin"
umask 077
R=$(dirname "$(readlink -f "$0")")
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$R/paket.py" "$W" || { echo "ABBRUCH: blockierender Fund (nur Dateinamen):"; grep '^BLOCK' "$W/FUNDE.txt"; exit 3; }
# Protokollkopie der Recherche-Kachel (Nr. 297, E-R-12): getrennt von den Schluesseln; fehlt die Datei, bleibt alles wie bisher
PK=""
if [ -f "$R/protokollkopie.sh" ]; then
  . "$R/protokollkopie.sh"
  protokollkopie_paket "$W" || echo "WARNUNG: Protokollkopie nicht aufgenommen" >&2
  [ -f "$W/recherche-protokollkopie.tar" ] && PK=$(protokollkopie_stand)
fi
H=$(sha256sum "$W/text.tar" | cut -d' ' -f1)
for b in "$W"/*.bundle; do [ -f "$b" ] && H="$H$(sha256sum "$b" | cut -d' ' -f1)"; done
[ -f "$W/recherche-protokollkopie.tar" ] && H="$H$(sha256sum "$W/recherche-protokollkopie.tar" | cut -d' ' -f1)"
H=$(printf '%s' "$H" | sha256sum | cut -d' ' -f1)
if [ -f "$R/aktuell/INHALT.sha256" ] && [ "$(cat "$R/aktuell/INHALT.sha256")" = "$H" ]; then echo "Keine Aenderung seit der letzten Sicherung."; exit 0; fi
mkdir -p "$R/aktuell.neu"
age -R "$R/empfaenger.txt" -o "$R/aktuell.neu/text.tar.xz.age" < <(xz -9 -c "$W/text.tar")
for b in "$W"/*.bundle; do [ -f "$b" ] && age -R "$R/empfaenger.txt" -o "$R/aktuell.neu/$(basename "$b").age" < "$b"; done
if [ -f "$W/recherche-protokollkopie.tar" ]; then
  age -R "$R/empfaenger.txt" -o "$R/aktuell.neu/recherche-protokollkopie.tar.age" < "$W/recherche-protokollkopie.tar"
  printf '%s\n' "$PK" > "$R/aktuell.neu/PROTOKOLLKOPIE.sha256"
fi
if [ ! -f "$W/recherche-protokollkopie.tar" ] && [ -f "$R/aktuell/recherche-protokollkopie.tar.age" ]; then
  # Protokollkopie diesmal nicht aufgenommen (Fehler, zu gross, Ordner weg): die letzte gesicherte Fassung NICHT verlieren
  cp -p "$R/aktuell/recherche-protokollkopie.tar.age" "$R/aktuell/PROTOKOLLKOPIE.sha256" "$R/aktuell.neu/" 2>/dev/null || true
fi
cp "$W/FUNDE.txt" "$R/aktuell.neu/FUNDE.txt"; printf '%s\n' "$H" > "$R/aktuell.neu/INHALT.sha256"
date -u +%Y-%m-%dT%H:%M:%SZ > "$R/aktuell.neu/STAND.txt"
rm -rf "$R/aktuell"; mv "$R/aktuell.neu" "$R/aktuell"
cd "$R"; git add -A
git commit -q -m "Sicherung $(cat aktuell/STAND.txt)" && echo "Commit: $(git rev-parse --short HEAD)"
if [ "${1:-}" = "--push" ]; then git push -q origin HEAD:main && echo "Gepusht."; fi

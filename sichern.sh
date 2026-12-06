#!/bin/bash
# Sichert Texte, Memory, Skills, Doku und lokale Git-Staende verschluesselt (age) in dieses Repo. Aufruf: sichern.sh [--push]
set -euo pipefail
export PATH="$PATH:/home/support/.local/c2c-tools/bin"
umask 077
R=$(dirname "$(readlink -f "$0")")
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$R/paket.py" "$W" || { echo "ABBRUCH: blockierender Fund (nur Dateinamen):"; grep '^BLOCK' "$W/FUNDE.txt"; exit 3; }
H=$(sha256sum "$W/text.tar" | cut -d' ' -f1)
for b in "$W"/*.bundle; do [ -f "$b" ] && H="$H$(sha256sum "$b" | cut -d' ' -f1)"; done
H=$(printf '%s' "$H" | sha256sum | cut -d' ' -f1)
if [ -f "$R/aktuell/INHALT.sha256" ] && [ "$(cat "$R/aktuell/INHALT.sha256")" = "$H" ]; then echo "Keine Aenderung seit der letzten Sicherung."; exit 0; fi
mkdir -p "$R/aktuell.neu"
age -R "$R/empfaenger.txt" -o "$R/aktuell.neu/text.tar.xz.age" < <(xz -9 -c "$W/text.tar")
for b in "$W"/*.bundle; do [ -f "$b" ] && age -R "$R/empfaenger.txt" -o "$R/aktuell.neu/$(basename "$b").age" < "$b"; done
cp "$W/FUNDE.txt" "$R/aktuell.neu/FUNDE.txt"; printf '%s\n' "$H" > "$R/aktuell.neu/INHALT.sha256"
date -u +%Y-%m-%dT%H:%M:%SZ > "$R/aktuell.neu/STAND.txt"
rm -rf "$R/aktuell"; mv "$R/aktuell.neu" "$R/aktuell"
cd "$R"; git add -A
git commit -q -m "Sicherung $(cat aktuell/STAND.txt)" && echo "Commit: $(git rev-parse --short HEAD)"
if [ "${1:-}" = "--push" ]; then git push -q origin HEAD:main && echo "Gepusht."; fi

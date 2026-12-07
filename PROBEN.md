# Rueckspielproben
| Datum | Weg | Umfang | Ergebnis |
|---|---|---|---|
| 2026-12-06 | B (dieses Repo) | komplett in leeres Verzeichnis (3046 Dateien, 3 Git-Buendel) | 3046 Dateien, 1 seit der Sicherung geaendert; CLAUDE.md identisch; Buendel fuegten die nur lokalen Zweige in eine frische Kopie von c2c-fleet ein |
| 2026-12-06 | A (PBS home-extra) | Teilrueckspielung (CLAUDE.md, data/doku-struktur, key-backup-tool) | identisch; .ssh/.pbs-keys wie vorgesehen nicht enthalten |
| 2026-12-06 | A (PBS claude-data) | Teilrueckspielung (Einstellungen, eine Memory-Datei) | beide Dateien kamen zurueck (Snapshot 2026-12-06T04:00Z) |
| 2026-12-06 | B (Repo) auf zweiter Admin-Box (alter Laptop, Windows 11, WSL Debian 13 frisch, Benutzer anders als support) | Archiv aus Bitwarden entschluesselt, age-Schluessel + Deploy-Schluessel eingelegt, Repo per SSH geklont, wiederherstellen.sh mit Parametern | CLAUDE.md-Pruefsumme gleich Hauptbox (e36adb8a97939f2b), Memory-Dateien und 3 Git-Buendel da; c2c-fleet.bundle hat 6 Zweige, 8 Basis-Commits liegen alle im GitHub-Fleet (Zusatzbuendel, verify nur mit Basis); Hinweise: git bundle verify braucht ein Repo, wiederherstellen.sh mit Zielordner und Schluesseldatei als Parameter, Windows-Benutzer unter /mnt/c/Users pruefen |
| offen | A (PBS) | komplett auf frischem System | braucht PBS-Zugangswerte aus Bitwarden; nur Teilproben A am 12-06 |

# c2c-claude-backup (privat)
Verschluesselte Sicherung der Claude-Code-Umgebung (WSL `wsl-support`): CLAUDE.md, Memory, Skills, Einstellungen, Doku aus `data/`, Laufzettel, Git-Staende die nur lokal liegen. Alles in `aktuell/` ist mit **age** fuer zwei Empfaenger verschluesselt (`empfaenger.txt`): Betriebsschluessel und versiegelter Notfallschluessel. Ohne einen dieser Schluessel ist der Inhalt unlesbar.

**Nicht enthalten:** SSH-Schluessel, PBS-Schluessel, age-Schluessel, WireGuard, Chatverlaeufe (liegen auf Papier/Bitwarden bzw. nur im PBS).
Zweiter Weg (vollstaendig, auch Verlaeufe): PBS-Namensraum `wsl-support`, taeglich 05:00, siehe ANLEITUNG.md.

* `sichern.sh [--push]` sichert, `wiederherstellen.sh [Ziel] [Schluessel]` entschluesselt in einen neuen Ordner.
* Wiederherstellung von Null: **ANLEITUNG.md**.

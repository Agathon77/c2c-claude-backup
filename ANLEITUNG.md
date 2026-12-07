# Wiederherstellung nach Totalausfall des Arbeitsrechners (WSL mit Claude Code)
Stand 2026-12-06. Ziel: wieder arbeitsfaehig mit denselben Regeln, Memory, Skills und Git-Staenden.

## 0 Was gesichert ist und was nicht
| Weg | Inhalt | Schluessel |
|---|---|---|
| **A PBS** (taeglich 05:00, Namensraum `wsl-support`, offsite) | `~/.claude` komplett (`claude-data`) und `home-extra` (CLAUDE.md, data/, c2c-fleet inkl. Worktrees, shopify, Tools) | PBS-Schluessel `wsl-support.enc` (Papier/Bitwarden, Kopie in der Schluesselsicherung) |
| **B dieses Repo** | Texte, Memory, Skills, Doku, Git-Buendel lokaler Staende, Patches nicht eingecheckter Arbeit | age (Betriebsschluessel oder Notfallschluessel) |
| nicht gesichert | `~/.ssh`, `~/.pbs-keys`, `~/.config/sops`, WireGuard, Chatverlaeufe in B, Claude-Login | Papier/Bitwarden (Schluesselsicherung, 30 QR-Karten + Archiv) |

## 1 Neuer Rechner
1. Windows aktuell, WSL2 mit Ubuntu oder Debian installieren (`wsl --install -d Ubuntu`, in PowerShell). Benutzername egal (Probe 12-06: Debian 13, anderer Name); bei Debian hat `root` kein Kennwort, `sudo` ggf. mit `wsl -d Debian -u root` und `apt install sudo` nachruesten. Windows-Dateien liegen unter `/mnt/c/Users/<Windows-Benutzer>/Downloads` (Ordner mit `ls /mnt/c/Users` pruefen, der Rechnername ist meist NICHT der Benutzer). Pakete: `sudo apt install -y git gpg xz-utils tar python3 age openssh-client`.
2. Bitwarden oeffnen: Anhang `c2c-schluessel-<Datum>.tar.gpg` holen, mit der Passphrase entschluesseln (`gpg -d`), in ein **leeres** Verzeichnis entpacken.
3. Aus dem Entpackten zurueck an die Originalorte: `~/.ssh/*`, `~/.config/sops/age/keys.txt` (Betriebsschluessel), `~/.pbs-keys/wsl-support.enc`, `~/.claude/c2c-keys/*`. Rechte: Dateien 600, Ordner 700.
   Ist auch das Bitwarden-Archiv weg: Papierkarten per QR einlesen (Schluesselsicherung-Anleitung), Notfallschluessel steht im Tresor.
4. Werkzeuge: `git`, `python3`, `xz-utils`, `tar`; `age` und `sops` nach `~/.local/c2c-tools/bin` (GitHub-Releases), `proxmox-backup-client` (PBS-Repo), Claude Code (Anthropic-Anleitung), anmelden.

## 2 Weg B: aus diesem Repo (schnell, nur Texte, ca. 10 Minuten)
```
git clone git@github.com-claudebackup:Agathon77/c2c-claude-backup.git ~/c2c-claude-backup   # SSH-Host-Eintrag siehe unten
cd ~/c2c-claude-backup && ./wiederherstellen.sh        # nach ~/wiederherstellung-<Zeit>
```
SSH-Eintrag in `~/.ssh/config`: `Host github.com-claudebackup` mit `HostName github.com`, `User git`, `IdentityFile ~/.ssh/id_ed25519_c2c_claude_backup`, `IdentitiesOnly yes` (der Schluessel kommt aus der Schluesselsicherung; ist er verloren: in GitHub unter Settings, Deploy keys des Repos einen neuen eintragen).
Ohne Betriebsschluessel: `./wiederherstellen.sh <Ziel> <Notfallschluessel-Datei>`.
Auf anderem Benutzer als `support`: Ziel und Schluesseldatei immer angeben, z. B. `./wiederherstellen.sh ~/wiederherstellung ~/.config/sops/age/keys.txt` (die Vorgaben im Skript zeigen auf /home/support).

## 3 Weg A: aus dem PBS (vollstaendig)
```
export PBS_REPOSITORY='wsl-support@pbs!pve-storage@<PBS-Adresse>:c2c-backup'   # Adresse und Zugangskennung: Portal-Konfiguration / Bitwarden
export PBS_PASSWORD=...  PBS_FINGERPRINT=...
proxmox-backup-client snapshot list --ns wsl-support
proxmox-backup-client restore host/claude-data/<Zeitstempel> claude-data.pxar ~/.claude-wiederhergestellt --ns wsl-support --keyfile ~/.pbs-keys/wsl-support.enc
proxmox-backup-client restore host/home-extra/<Zeitstempel> home-extra.pxar ~/home-wiederhergestellt --ns wsl-support --keyfile ~/.pbs-keys/wsl-support.enc
```
Zugangswerte stehen nicht in diesem Repo.

## 4 Einspielen (nie blind ueberschreiben)
1. Wiederhergestelltes mit dem Rechner vergleichen: `diff -rq <wiederhergestellt>/home/support/.claude/projects/-home-support/memory ~/.claude/projects/-home-support/memory`.
2. `CLAUDE.md` nach `~/CLAUDE.md`; Memory nach `~/.claude/projects/-home-support/memory/`; Skills nach `~/.claude/skills/`; `settings.json` nach `~/.claude/` (Hooks/Pfade pruefen).
3. Git: `git clone <wiederhergestellt>/git/c2c-fleet.bundle` ist nur der **Zusatz** (Commits, die nur lokal lagen): zuerst `git clone git@github.com-c2cfleet:Agathon77/C2C-Fleet.git ~/c2c-fleet`, dann `git -C ~/c2c-fleet fetch <bundle> 'refs/heads/*:refs/heads/*'`. Nicht eingecheckte Arbeit: `patches/*.patch` mit `git apply`. `git bundle verify` laeuft nur in einem Git-Repo und meldet bei Zusatzbuendeln fehlende Basis-Commits, die im GitHub-Fleet liegen (Probe 12-06: 8 Basis-Commits, alle im Fleet); `git bundle list-heads` geht ohne Repo.
4. Claude Code in `~` starten, dann: Laufzettel (`memory/laufzettel/`) und `MEMORY.md` lesen lassen. Sitzungs-Erinnerungen (Crons) neu anlegen, Chats neu starten.

## 5 Pruefen
`./sichern.sh` laeuft ohne Fehler; `proxmox-backup-client snapshot list --ns wsl-support` zeigt heutigen Stand; ein Test-Chat findet CLAUDE.md und Memory.
Letzte Rueckspielprobe: siehe Eintrag in `PROBEN.md`.

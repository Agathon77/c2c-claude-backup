#!/usr/bin/env python3
"""Stellt die Sicherungspakete zusammen (nur lesend am Quellsystem). Aufruf: paket.py <Arbeitsordner>
Ergebnis im Arbeitsordner: text.tar (deterministisch, unverschluesselt!), *.bundle (Git), FUNDE.txt (Warnungen, nur Dateinamen).
Nie enthalten: ~/.ssh, ~/.pbs-keys, ~/.config/sops, ~/.claude/c2c-keys (ausser README), Verlaeufe, Dateien >1 MB, Schluessel-/Kennwortdateien."""
import os, re, sys, tarfile, subprocess, glob, io, hashlib

H = '/home/support'
W = sys.argv[1]
SKIP_DIR = {'.git', 'node_modules', '__pycache__', 'venv', '.venv', 'build', '.pio', '.cache', 'managed_components', 'pio-core', 'pio-venv'}
SKIP_NAME = re.compile(r'(\.key|\.pem|\.pw|\.enc|\.private|\.p12|\.pfx|\.pyc|\.age)$|(^|/)(id_[a-z0-9_]+|keys\.txt)$|secret|passw|kennwort|zugang|credential', re.I)
TEXT = re.compile(r'\.(md|py|sh|html|json|txt|tsv|yml|yaml|conf|cfg|toml|service|timer|cron|mk|js|css)$|(^|/)(Dockerfile|Makefile)$', re.I)
HARD = [('privater Schluessel', r'-----BEGIN [A-Z ]*PRIVATE KEY'), ('age-Geheimschluessel', r'AGE-SECRET-KEY-1[0-9A-Z]{20,}'),
        ('GitHub-Token', r'gh[pousr]_[A-Za-z0-9]{30,}'), ('API-Schluessel', r'sk-(ant-)?[A-Za-z0-9_-]{30,}'), ('Telegram-Token', r'\b\d{8,10}:[A-Za-z0-9_-]{35}\b')]
WARN = [('Kennwort-Zuweisung', r'(?i)(passwort|password|kennwort)\s*[:=]\s*[`"\']?(?=[^\s`"\']*\d)(?=[^\s`"\']*[A-Za-z])[^\s`"\'<>{}$/]{10,}')]
funde, harte = [], []
dateien = {}

def hinzu(pfad, arc=None):
    if not os.path.isfile(pfad) or os.path.islink(pfad) or os.path.getsize(pfad) > 1_000_000: return
    rel = arc or os.path.relpath(pfad, '/')
    if SKIP_NAME.search(rel) or not (TEXT.search(rel) or rel.endswith('CLAUDE.md')): return
    dateien[rel] = pfad

def baum(wurzel, tief=99):
    for d, ds, fs in os.walk(wurzel):
        ds[:] = sorted(x for x in ds if x not in SKIP_DIR)
        if d[len(wurzel):].count('/') >= tief: ds[:] = []
        for f in sorted(fs): hinzu(os.path.join(d, f))

hinzu(H + '/CLAUDE.md')
baum(H + '/.claude/projects/-home-support/memory')
baum(H + '/.claude/skills')
baum(H + '/.claude/agents')
for f in ('settings.json', 'settings.local.json', 'CLAUDE.md'): hinzu(H + '/.claude/' + f)
hinzu(H + '/.claude/c2c-keys/README.md')
hinzu(H + '/c2c-fleet/.claude/settings.local.json')
baum(H + '/data')
for v in ('key-backup-tool', 'tools', 'c2c-backups', 'ClaudeExperience', 'immobilienverwaltung', 'immobilienverwaltung-codex-review'): baum(H + '/' + v)
hinzu(H + '/claude-data-backup.sh.__nie__')

tar = tarfile.open(os.path.join(W, 'text.tar'), 'w', format=tarfile.PAX_FORMAT)
for rel in sorted(dateien):
    p = dateien[rel]
    try: roh = open(p, 'rb').read()
    except OSError: continue
    s = roh.decode('utf-8', 'ignore')
    for n, pat in HARD:
        if re.search(pat, s): harte.append((n, rel))
    for n, pat in WARN:
        if re.search(pat, s): funde.append((n, rel))
    ti = tarfile.TarInfo(rel); ti.size = len(roh); ti.mtime = 0; ti.mode = 0o600; ti.uname = ti.gname = ''
    tar.addfile(ti, io.BytesIO(roh))
# Sicherungsskript ohne Zugangswerte
src = open(H + '/claude-data-backup.sh').read()
src = re.sub(r'(?m)^(\s*(?:export\s+)?(?:PBS_PASSWORD|PBS_FINGERPRINT|FINGERPRINT)=).*$', r'\1"<aus Bitwarden / Portal-Konfiguration>"', src)
b = src.encode(); ti = tarfile.TarInfo('home/support/claude-data-backup.sh'); ti.size = len(b); ti.mtime = 0; ti.mode = 0o600
tar.addfile(ti, io.BytesIO(b))
# nicht eingecheckte Aenderungen der Arbeitsverzeichnisse als Patch
def git(w, *a): return subprocess.run(['git', '-C', w, *a], capture_output=True).stdout
wts = [l[9:].decode() for l in git(H + '/c2c-fleet', 'worktree', 'list', '--porcelain').splitlines() if l.startswith(b'worktree ')]
for w in wts + [H + '/shopify-konfigurator', H + '/immobilienverwaltung']:
    if not os.path.isdir(w): continue
    d = git(w, 'diff', '--binary', 'HEAD')
    neu = [f for f in git(w, 'ls-files', '--others', '--exclude-standard').decode().splitlines() if not SKIP_NAME.search(f) and not f.startswith(('secrets/', '.claude/'))]
    if d:
        ti = tarfile.TarInfo('patches/%s.patch' % os.path.basename(w)); ti.size = len(d); ti.mtime = 0; tar.addfile(ti, io.BytesIO(d))
    for f in neu:
        q = os.path.join(w, f)
        if os.path.isfile(q) and os.path.getsize(q) < 1_000_000:
            roh = open(q, 'rb').read(); ti = tarfile.TarInfo('patches/neu/%s/%s' % (os.path.basename(w), f)); ti.size = len(roh); ti.mtime = 0; tar.addfile(ti, io.BytesIO(roh))
tar.close()
# Git-Buendel: nur Commits, die nicht auf einem Remote liegen (ohne Remote: alles)
for r in sorted({H + '/c2c-fleet', H + '/shopify-konfigurator', H + '/immobilienverwaltung', H + '/immobilienverwaltung-codex-review', H + '/ClaudeExperience'}):
    if not os.path.isdir(r + '/.git'): continue
    args = ['--all'] if not git(r, 'remote').strip() else ['--branches', '--not', '--remotes']
    ziel = os.path.join(W, os.path.basename(r) + '.bundle')
    subprocess.run(['git', '-C', r, 'bundle', 'create', ziel, *args], capture_output=True)
    if os.path.exists(ziel) and os.path.getsize(ziel) == 0: os.remove(ziel)
with open(os.path.join(W, 'FUNDE.txt'), 'w') as o:
    for n, f in funde: o.write('WARNUNG %s: %s\n' % (n, f))
    for n, f in harte: o.write('BLOCK %s: %s\n' % (n, f))
print('Dateien im Textpaket: %d, Warnungen: %d, blockierende Funde: %d' % (len(dateien), len(funde), len(harte)))
sys.exit(3 if harte else 0)

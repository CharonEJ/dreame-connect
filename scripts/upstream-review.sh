#!/usr/bin/env bash
# upstream-review.sh <neuer-tag> [--base <tag>]
#
# Holt Tasshack/dreame-vacuum und zeigt den Diff zwischen der festgelegten Upstream-Basis (aus FORK.md)
# und <neuer-tag>, nur für custom_components/. Warnt deutlich bei allem, was dieser Fork bewusst entfernt
# hat oder was ein Sicherheitsrisiko sein kann.
#
# Ausgabe: Zusammenfassung und Warnungen auf stdout, vollständiger Diff in upstream-review/<basis>..<tag>.diff
# Exit-Code: 0 = keine Warnungen, 2 = Warnungen (Diff genau prüfen!), 1 = Fehler
#
# Merged wird hier NICHTS. Siehe CLAUDE.md: Diff dem Nutzer zeigen, erst nach seinem OK mergen.

set -euo pipefail

UPSTREAM_URL="https://github.com/Tasshack/dreame-vacuum"
PATHSPEC="custom_components/"

die() { echo "FEHLER: $*" >&2; exit 1; }

[ $# -ge 1 ] || die "Aufruf: $0 <neuer-tag> [--base <tag>]"
NEW="$1"; shift
BASE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) BASE="${2:?--base braucht einen Tag}"; shift 2 ;;
    *) die "unbekanntes Argument: $1" ;;
  esac
done

ROOT="$(git rev-parse --show-toplevel)" || die "nicht in einem Git-Repo"
cd "$ROOT"

if [ -z "$BASE" ]; then
  BASE="$(sed -n 's/^| Tag | `\([^`]*\)` |$/\1/p' FORK.md | head -1)"
  [ -n "$BASE" ] || die "Upstream-Basis nicht in FORK.md gefunden (Zeile '| Tag | \`vX.Y.Z\` |'). Mit --base angeben."
fi

if ! git remote get-url upstream >/dev/null 2>&1; then
  git remote add upstream "$UPSTREAM_URL"
fi
echo "Hole upstream ($UPSTREAM_URL) ..."
git fetch --quiet --tags upstream

git rev-parse -q --verify "refs/tags/$BASE^{commit}" >/dev/null || die "Basis-Tag $BASE nicht gefunden"
git rev-parse -q --verify "refs/tags/$NEW^{commit}" >/dev/null || die "Tag $NEW nicht gefunden"

BASE_SHA="$(git rev-parse "$BASE^{commit}")"
NEW_SHA="$(git rev-parse "$NEW^{commit}")"
git merge-base --is-ancestor "$BASE_SHA" "$NEW_SHA" || echo "HINWEIS: $NEW baut nicht linear auf $BASE auf."

OUTDIR="$ROOT/upstream-review"
mkdir -p "$OUTDIR"
DIFF="$OUTDIR/$BASE..$NEW.diff"
git diff --no-color "$BASE_SHA" "$NEW_SHA" -- "$PATHSPEC" > "$DIFF"

echo
echo "=== Upstream-Review: $BASE ($(git rev-parse --short "$BASE_SHA")) -> $NEW ($(git rev-parse --short "$NEW_SHA")) ==="
case "$NEW" in *b[0-9]*|*beta*|*rc*|*alpha*) echo "ACHTUNG: $NEW sieht nach einer Vorabversion aus." ;; esac
echo
git --no-pager diff --stat=120 "$BASE_SHA" "$NEW_SHA" -- "$PATHSPEC" | tail -40
echo
echo "Vollständiger Diff: ${DIFF#"$ROOT/"}"
echo

# Die Prüfungen laufen isoliert (-I) und lesen nur Git-Objekte, kein Code aus dem Repo wird importiert.
set +e
python3 -I - "$BASE_SHA" "$NEW_SHA" "$PATHSPEC" "$DIFF" <<'PY'
import ast, base64, json, re, subprocess, sys, zlib

base, new, pathspec, diff_path = sys.argv[1:5]
warnings = []

def warn(cat, msg):
    warnings.append((cat, msg))

def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True).stdout.decode("utf-8", "replace")

def show(rev, path):
    try:
        return git("show", f"{rev}:{path}")
    except subprocess.CalledProcessError:
        return None

def files(rev):
    return set(git("ls-tree", "-r", "--name-only", rev, "--", pathspec).split())

# Hinzugefügte Zeilen je Datei aus dem Diff
added = {}
cur = None
lineno = 0
for line in open(diff_path, encoding="utf-8", errors="replace"):
    if line.startswith("+++ "):
        cur = line[6:].strip() if line.startswith("+++ b/") else None
        continue
    m = re.match(r"^@@ -\d+(?:,\d+)? \+(\d+)", line)
    if m:
        lineno = int(m.group(1)) - 1
        continue
    if cur is None:
        continue
    if line.startswith("+"):
        lineno += 1
        added.setdefault(cur, []).append((lineno, line[1:].rstrip("\n")))
    elif not line.startswith("-"):
        lineno += 1

def where(f, n):
    return f"{f}:{n}"

nf = files(new)
bf = files(base)

# 1. frontend.py / Lizenz-Client / Karte
for f in sorted(nf):
    if f.endswith("/frontend.py"):
        warn("LIZENZ", f"{f} existiert in {new[:7]} (Lizenz-Client der Dreame Vacuum Card)")
LICENSE_PAT = re.compile(r"tasshack\.com|frontend\.js|lovelace|register_static_path|StaticPathConfig|async_register_command|"
                         r"\bDVC\b|dvc_key|CONF_DVC|FRONTEND\b|import_module\(|license|purchase|subscription", re.I)
for f, lines in added.items():
    for n, l in lines:
        if LICENSE_PAT.search(l):
            warn("LIZENZ", f"{where(f, n)}: {l.strip()[:160]}")

# 2. Neue Hostnamen / URLs
ALLOWED = re.compile(r"(^|\.)(dreame\.tech|mova-tech\.com|trouver-tech\.com|xiaomi\.com|mi\.com|home-assistant\.io)$", re.I)
URL_PAT = re.compile(r"(?:https?|wss?|mqtts?|tcp|ssl)://([^/\"'\s:{}]+)", re.I)
HOST_PAT = re.compile(r"[\"']([a-z0-9-]+(?:\.[a-z0-9-]+)*\.(?:com|net|org|io|cn|tech|de|xyz|dev|app|cloud|me|co))[\"'/:]", re.I)
IP_PAT = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
for f, lines in added.items():
    for n, l in lines:
        hosts = set(URL_PAT.findall(l)) | set(HOST_PAT.findall(l))
        for h in hosts:
            if not ALLOWED.search(h) and not h.startswith("github.com"):
                warn("ENDPUNKT", f"{where(f, n)}: neuer Host '{h}': {l.strip()[:140]}")
        if re.search(r"https?://", l) and not hosts:
            warn("ENDPUNKT", f"{where(f, n)}: dynamische URL: {l.strip()[:140]}")
        for ip in IP_PAT.findall(l):
            if not ip.startswith(("0.", "127.", "255.")):
                warn("ENDPUNKT", f"{where(f, n)}: IP-Adresse {ip}: {l.strip()[:120]}")

# Kodierte Stringtabelle des Dreame-Protokolls (enthält Hostnamen) vergleichen
def dreame_strings(rev):
    src = show(rev, "custom_components/dreame_vacuum/dreame/protocol.py")
    if not src:
        return None
    try:
        for node in ast.parse(src).body:
            tgt = node.target if isinstance(node, ast.AnnAssign) else (node.targets[0] if isinstance(node, ast.Assign) else None)
            if getattr(tgt, "id", None) == "DREAME_STRINGS":
                return json.loads(zlib.decompress(base64.b64decode(ast.literal_eval(node.value)), zlib.MAX_WBITS | 32))
    except Exception as ex:
        warn("ENDPUNKT", f"DREAME_STRINGS in {rev[:7]} nicht dekodierbar: {ex}")
    return None
old_s, new_s = dreame_strings(base), dreame_strings(new)
if old_s is not None and new_s is not None and old_s != new_s:
    added_strings = [s for s in new_s if s not in old_s]
    warn("ENDPUNKT", f"Kodierte Stringtabelle DREAME_STRINGS geändert, neue Einträge: {added_strings}")
    for s in added_strings:
        if isinstance(s, str) and re.search(r"\.[a-z]{2,}(\.|$)|://", s) and not ALLOWED.search(s.lstrip(".")):
            warn("ENDPUNKT", f"DREAME_STRINGS enthält neuen Host/URL: {s!r}")

# 3. requires_auth = False / neue Views
for f, lines in added.items():
    for n, l in lines:
        if re.search(r"requires_auth\s*=\s*False", l):
            warn("VIEW", f"{where(f, n)}: requires_auth = False")
        elif re.search(r"register_view\(|class \w+\((HomeAssistantView|CameraView)\)", l):
            warn("VIEW", f"{where(f, n)}: neue/geänderte HTTP-View: {l.strip()[:140]}")

# 4. Requirements / Manifest
def manifest(rev):
    s = show(rev, "custom_components/dreame_vacuum/manifest.json")
    return json.loads(s) if s else {}
mb, mn = manifest(base), manifest(new)
for key in ("requirements", "dependencies", "after_dependencies"):
    a, b = set(mb.get(key, [])), set(mn.get(key, []))
    if a != b:
        warn("REQUIREMENTS", f"manifest.json {key}: neu {sorted(b - a)}, entfernt {sorted(a - b)}")

# 5. Base64-Blobs und 6. Obfuskation / dynamische Ausführung
B64 = re.compile(r"[\"']([A-Za-z0-9+/]{200,}={0,2})[\"']?")
DANGER = re.compile(r"(^|[^.\w])(eval|exec|compile)\(|__import__|importlib|marshal\.|pickle\.|subprocess|os\.system|"
                    r"os\.popen|bytes\.fromhex\(|codecs\.decode|__file__|hashlib\.\w+\(.*(open|read_bytes)|"
                    r"urlretrieve|ctypes|requests\.get\(.*\.(py|js)\b")
ALIAS = re.compile(r"^\s*(?:from\s+\S+\s+)?import\s+.*\bas\s+[A-Za-z]{1,2}\b")
for f, lines in added.items():
    for n, l in lines:
        m = B64.search(l)
        if m:
            raw = m.group(1)
            kind = "?"
            try:
                b = base64.b64decode(raw + "=" * (-len(raw) % 4))
                if b[:4] == b"\x89PNG": kind = "PNG"
                elif b[:3] == b"GIF": kind = "GIF"
                elif b[:3] == b"\xff\xd8\xff": kind = "JPEG"
                elif b[:2] == b"\x1f\x8b":
                    try:
                        inner = zlib.decompress(b, zlib.MAX_WBITS | 32)[:40]
                        kind = f"gzip -> {inner!r}"
                    except Exception:
                        kind = "gzip"
                else:
                    kind = repr(b[:24])
            except Exception:
                kind = "nicht dekodierbar"
            sev = "BLOB" if kind in ("PNG", "GIF", "JPEG") else "BLOB!"
            warn(sev, f"{where(f, n)}: Base64-Blob ({len(raw)} Zeichen, Inhalt: {kind})")
        if DANGER.search(l):
            warn("CODE", f"{where(f, n)}: {l.strip()[:160]}")
        if ALIAS.search(l):
            warn("OBFUSKATION", f"{where(f, n)}: Import mit Kurzalias: {l.strip()[:140]}")
        if len(l) > 1000 and not B64.search(l):
            warn("OBFUSKATION", f"{where(f, n)}: sehr lange Codezeile ({len(l)} Zeichen)")

# 7. Was dieser Fork entfernt hat
REMOVED = re.compile(r"STREAM_VIDEO|STREAM_AUDIO|call_stream_|stream_session|STREAM_AGORA|STREAM_TX|STREAM_ALI|"
                     r"webrtc|WebRTC|rtsp|async_handle_web_rtc|stream_source|CameraObstacle|obstacle_image\(|obstacle_history_image|get_aes_key|"
                     r"camera_resources_proxy|CameraResourcesView", re.I)
for f, lines in added.items():
    for n, l in lines:
        if REMOVED.search(l):
            warn("ENTFERNT", f"{where(f, n)}: betrifft im Fork entfernten Code: {l.strip()[:140]}")

# Neue Dateien
for f in sorted(nf - bf):
    warn("DATEI", f"neue Datei: {f}")

ORDER = ["LIZENZ", "ENDPUNKT", "VIEW", "CODE", "OBFUSKATION", "BLOB!", "REQUIREMENTS", "ENTFERNT", "DATEI", "BLOB"]
if not warnings:
    print("Keine Warnungen. Diff trotzdem lesen.")
    sys.exit(0)
print(f"!!! {len(warnings)} WARNUNG(EN) !!!")
seen_blob = 0
for cat in ORDER:
    items = [m for c, m in warnings if c == cat]
    if not items:
        continue
    print(f"\n[{cat}] ({len(items)})")
    shown = items if cat != "BLOB" else items[:10]
    for m in shown:
        print("  - " + m)
    if len(items) > len(shown):
        print(f"  ... {len(items) - len(shown)} weitere Bild-Blobs")
sys.exit(2)
PY
rc=$?
set -e
echo
echo "Nächste Schritte (CLAUDE.md): Diff und Warnungen dem Nutzer zeigen, erst nach OK mergen,"
echo "danach entfernte Teile erneut prüfen, SECURITY-REVIEW.md und FORK.md aktualisieren, Release -fork.N."
exit $rc

# CLAUDE.md – Projektregeln für diesen Fork

Dieses Repo ist ein bereinigter Fork von [Tasshack/dreame-vacuum](https://github.com/Tasshack/dreame-vacuum) (MIT).
Die festgelegte Upstream-Basis steht in `FORK.md` (Tag und Commit-Hash).

## Was dieser Fork ist
- Die Home-Assistant-Integration `dreame_vacuum` **ohne** proprietäre „Dreame Vacuum Card“, ohne Lizenz-Client
  (`frontend.py`, DVC-Key) und ohne Live-Kamera-Streaming.
- Alles andere bleibt wie upstream: Steuerung, Räume, Karte als camera-Entity (gerendertes Bild, kein Video),
  Sensoren, Verbrauchsmaterial.
- Die Domain bleibt `dreame_vacuum`. Versionen heißen `v<upstream-version>-fork.N`.

## Harte Regeln
1. **Kein** Code, der Server des Upstream-Autors kontaktiert (`*.tasshack.com` o. ä.), eigene Dateien hasht
   (Integritäts- oder DRM-Prüfung), Code entschlüsselt, obfuskierten Code ausführt oder Kauf- oder Werbehinweise zeigt.
2. **Kein** Live-Stream-Start aus HA heraus (keine Stream-Services, -Views, -Relays oder -Protokollfunktionen).
3. Ausgehende Verbindungen nur zur Dreame-Cloud, zur Xiaomi-Cloud und zum lokalen Gerät. Jeder neue Endpunkt muss
   in `SECURITY-REVIEW.md` stehen.
4. Keine HTTP-Views mit `requires_auth = False`.
5. Passwörter, Tokens und Schlüssel dürfen nie geloggt werden, auch nicht auf Debug-Level.
6. Requirements in `manifest.json` exakt pinnen, außer HA legt das Paket selbst fest
   (`homeassistant/package_constraints.txt`). Dann nicht abweichend pinnen.
7. Nichts in einer laufenden Home-Assistant-Instanz des Nutzers anfassen. Hier wird nur am Repo gearbeitet.

## Upstream-Updates
- **Nur** über `scripts/upstream-review.sh <neuer-tag>`. Das Skript liest die Basis aus `FORK.md`, schreibt den
  vollständigen Diff nach `upstream-review/` (nicht eingecheckt) und endet mit Exit-Code 2, wenn es Warnungen gibt.
- Nur stabile Releases übernehmen (keine `b`/`beta`/`rc`-Tags), außer der Nutzer will es ausdrücklich.
- Dem Nutzer den Diff (Zusammenfassung und relevante Hunks) und **alle** Warnungen zeigen und bewerten.
  **Erst nach seinem ausdrücklichen OK mergen** (`git merge <neuer-tag>` auf einem Arbeits-Branch). Bei Konflikten
  bleiben die Entfernungen dieses Forks erhalten: `frontend.py`, DVC, Karten-Texte, Streaming, Hindernisfotos,
  `CameraResourcesView`, die Log-Schwärzung.
- Nach dem Merge:
  1. Entfernte Teile erneut prüfen (der CI-Job `fork-guard` und die Liste in `FORK.md` helfen dabei). Neue Teile mit
     derselben Funktion (Lizenz, Karte, Stream, Hindernisfotos) ebenfalls entfernen. Im Zweifel fragen.
  2. `python -m compileall -q custom_components`, Import-Test gegen die aktuelle HA-Version, hassfest grün.
  3. `SECURITY-REVIEW.md` vollständig aktualisieren (Endpunkte, Views, Blobs inkl. `DREAME_STRINGS`, MiniRacer-JS,
     Zugangsdaten und Logs, Restrisiken).
  4. `FORK.md` (Basis-Tag, Commit-Hash, Datum, Änderungsliste) und `manifest.json`-Version
     (`v<upstream-version>-fork.1`; bei Fork-eigenen Folge-Releases auf derselben Basis `-fork.2`, `-fork.3` …) setzen.
  5. Push, Tag und GitHub-Release mit Changelog **nur nach OK des Nutzers**.

## Arbeitsweise
- Größere Aufgaben in `PLAN.md` als nummerierte Schritte planen. Ein Commit pro Schritt, erledigte Schritte abhaken.
- Anhalten und fragen: vor dem Anlegen oder Pushen eines Repos bzw. von Releases und Tags, und immer, wenn unklar
  ist, ob Code zum Lizenz- oder Streaming-Teil gehört oder von Kernfunktionen gebraucht wird.

## Prüfungen vor jedem Commit an `custom_components/`
```bash
python -m compileall -q custom_components
ruff check custom_components
```

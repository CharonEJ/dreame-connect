# PLAN – bereinigter Fork von Tasshack/dreame-vacuum

Basis: **v2.0.3**, Commit `fec086caf064f2681e8bcc7be20a0d0ef54f444d` (03.11.2026).
Geprüft am 01.12.2026: Das ist das neueste stabile Release, und upstream `master` steht auf genau diesem Commit.

Regel: ein Commit pro Schritt, erledigte Schritte hier abhaken.
🛑 = vorher anhalten und nachfragen.

## Phase A – Basis
- [x] 1. Branch auf `v2.0.3` setzen (volle Upstream-Historie, Remote `upstream`), PLAN.md und CLAUDE.md (Projektregeln) hinzufügen.
- [x] 2. Klären, ob HACS private Custom Repositories unterstützt; Ergebnis in PLAN.md festhalten.
  - Ergebnis: **HACS unterstützt keine privaten Repos** („Private GitHub repositories can not be used with HACS at all.“, hacs/documentation `source/docs/faq/private_repositories.md`, Stand 17.10.2026).
  - Dieses Repo ist derzeit **privat** und muss vor der HACS-Installation öffentlich werden (Teil von Schritt 22, 🛑).
  - `zip_release` braucht ein hochgeladenes Zip-Asset pro Release. Ohne `zip_release` lädt HACS `custom_components/dreame_vacuum` direkt aus dem Release-Tag. Entscheidung in Schritt 14.

## Phase B – Lizenzmodul und Karte entfernen
- [x] 3. `frontend.py` löschen, `import_module`-Lader und `setup`/`remove`-Aufrufe in `__init__.py` entfernen.
- [x] 4. `const.py`: `FRONTEND` (ca. 240 KB Base64/gzip), `DVC` (PNG-Werbebild), `CONF_DVC_KEY` und Verwandtes entfernen.
- [x] 5. `config_flow.py`: Schritt `dvc`, DVC-Key-Feld in den Optionen, Link/Bild zu dvc.tasshack.com entfernen. Alte Options-Keys (`dvc_key` …) werden toleriert und ignoriert.
- [x] 6. `coordinator.py`, `diagnostics.py` und alle übrigen Stellen: Frontend- und DVC-Bezüge entfernen.
- [x] 7. `strings.json` und `translations/*.json`: DVC-Schritt und Texte entfernen (alle Sprachen, JSON muss gültig bleiben).
  - Entfernt: `config.step.dvc`, `invalid_key`, `dvc_key*`, `enter_dvc_key`, `get_dvc_key`. Die übrigen `entity_component.frontend_*`-Texte bleiben vorerst, weil `entity.py`, `camera.py` und `coordinator.raise_error` sie als Übersetzungsquelle nutzen. Offene Entscheidung: s. Abschlussbericht.
- [x] 8. Root-Skript `install` (lädt Releases von Tasshack) entfernen. `manifest.json`: `after_dependencies: lovelace` und `dependencies: http` entfernen, falls nach 3–7 nicht mehr nötig. Restsuche nach `tasshack`, Hashing eigener Dateien, Entschlüsselung, Kauf- oder Werbehinweisen. 🛑 bei Unklarheit.
  - `dependencies: http` bleibt: `camera.py` registriert HTTP-Views für Kartendaten. Keine weiteren Tasshack-Server, kein Hashing eigener Dateien, keine Kauf- oder Werbehinweise gefunden. Base64- und zlib-Stellen sowie die Entschlüsselung in `dreame/` gehören zum Geräte- und Cloud-Protokoll, sie kommen in Schritt 15.

## Phase C – Live-Kamera-Streaming entfernen
- [x] 9. Bestandsaufnahme Streaming (Upstream-Issue #1933): `camera.py`, `coordinator.py`, `dreame/device.py`, `dreame/protocol.py`, Services. Liste der Funde. 🛑, wenn etwas auch von Kernfunktionen genutzt wird.
  - **Befund:** Issue #1933 (19.10.2026) ist eine Machbarkeitsstudie. Stream-Start und HA-Relay sind dort *angekündigt*, in v2.0.3 gibt es im Python-Teil aber **keinen** Stream-Start, kein Relay, keine WebRTC- oder Stream-Views und keine Stream-Services. Der Player-Client steckt laut Maintainer in der (entfernten) Karte.
  - Vorhandene Bausteine:
    - `dreame/device.py:3757` `call_stream_audio_action`, `:3760` `call_stream_video_action`: **nirgends aufgerufen** (toter Code, könnten aber einen Stream starten).
    - `dreame/device.py:3766` `call_stream_action` und `:3763` `call_stream_property_action`: nur von `set_camera_light_brightness` (`:6177`) genutzt (Einstellung des Fülllichts, startet keinen Stream).
    - `dreame/types.py:1588-1591`, `:2014-2017` Aktionen `STREAM_VIDEO`, `STREAM_AUDIO`, `STREAM_PROPERTY`, `STREAM_CODE` (siid 10001).
    - `dreame/types.py:1447-1468`, `:1947-1968` Properties `STREAM_*` (Status, Keep-Alive, PIN-Code usw.). `dreame/device.py:439-449` abonniert sie, `:1764` wertet `STREAM_STATUS` aus.
    - `sensor.py:153` Sensor „Stream-Status“ (nur lesend: zeigt, ob App oder Cloud gerade streamt).
    - `dreame/types.py:3037-3039`, `:3139-3141` Fähigkeits-Flags `STREAM_AGORA`/`TX`/`ALI` (nur Info).
    - `switch.py:416/459/552`, `number.py:148`: Kamera-Einstellungen (Fülllicht, Sprachhinweis beim Streamen) als Geräte-Einstellungen.
    - `dreame/protocol.py:742/1119` `_stream_key`: speichert `iotId`, wird nicht weiter genutzt (irreführender Name).
    - `camera.py:779` `handle_async_still_stream`: MJPEG der **gerenderten Karte** (HA-Standard), kein Video.
- [x] 10. HA-Schicht: Stream-bezogene Entities entfernen (Entscheidung: „alles Stream-bezogene“): Sensor `stream_status`, Schalter `streaming_voice_prompt` und `camera_light_brightness_auto`, Zahl `camera_light_brightness`, Recorder- und Diagnose-Einträge. Die camera-Entity der Karte bleibt.
- [x] 11. `dreame/`: Stream-Aktionen (`STREAM_VIDEO/AUDIO/PROPERTY/CODE`), `call_stream_*`, `set_camera_light_brightness`, Stream-Status-Auswertung, Stream-Properties (`STREAM_*` außer `STREAM_PROPERTY`, `CAMERA_LIGHT_BRIGHTNESS`), Fähigkeits-Flags `STREAM_AGORA/TX/ALI`, `VIDEO_DYNAMIC_VENDOR`, `VIDEO_DURING_CLEANING`, die Stream-Prüfung in `follow_path` und das ungenutzte `_stream_key` entfernt. Keine Abhängigkeit wurde dadurch überflüssig.
  - Bewusst behalten: `STREAM_PROPERTY` nur lesend (Schreibrecht entzogen), weil `capability.camera_streaming` damit erkannt wird. Das Flag steuert Kernfunktionen (Karten-Rendering, Patrouillenfahrt, Personenfolgen). Ebenfalls behalten: die AI-Schalter am Gerät (Hindernisfoto-Upload abschaltbar) und der Fülllicht-Schalter `FILL_LIGHT` (Geräteeinstellung, keine Stream-Funktion).
- [x] 12. KI-Hindernisfotos: Liste, welcher Code sie abruft und anzeigt. 🛑 Du entscheidest, ich ändere hier nichts.
  - **Entscheidung: entfernen.** Erledigt: beide Views, `obstacle_image`/`obstacle_history_image`, `get_obstacle_image`, `get_aes_key` (RSA-Schlüsselaustausch mit dem Gerät, nur dafür genutzt), `render_obstacle_image`, Attribut `obstacle_picture` und die dadurch ungenutzten Importe. Hindernis-Icons auf der Karte und die AI-Schalter am Gerät bleiben.
  - Abruf: `dreame/map.py:1226` `get_obstacle_image` lädt das Foto erst bei Anfrage, entweder vom Gerät über die Dreame-Cloud-Datei-Bridge (`get_device_file`) oder aus dem Cloud-Speicher (`_get_file_url` → `get_file`), und entschlüsselt es mit AES. Aufrufer: `dreame/device.py:5981` `obstacle_image`, `:5988` `obstacle_history_image`.
  - Anzeige: `camera.py:176` `CameraObstacleView` (`/api/camera_map_obstacle_proxy/...`) und `camera.py:210` `CameraObstacleHistoryView`, beide mit HA-Authentifizierung über Kamera-Token. `camera.py:858/875/1074` rendern das Foto (Rahmen/Zuschnitt, `dreame/map.py:8909`). `camera.py:1320-1339` schreibt die Foto-URLs ins Attribut `obstacle_picture`.
  - Geräte-Schalter: `switch.py:263` (`AI_OBSTACLE_IMAGE_UPLOAD`, Upload der Fotos in die App/Cloud) und `switch.py:268` (`AI_OBSTACLE_PICTURE`). Damit lässt sich das Fotografieren am Gerät abschalten.
- [x] 12a. Entscheidung: `CameraResourcesView` (`/api/camera_resources_proxy/{entity_id}`, `requires_auth = False`, lieferte das Icon- und Ressourcen-Set der Karte ohne Anmeldung) samt `camera.resources()` entfernt. Nur die Karte hat ihn genutzt.
- [x] 12b. Entscheidung: Kartentexte `entity_component.frontend_action/config/message` entfernen, `frontend_title` behalten (wird von Python genutzt).
  - 11 Begriffe, die `coordinator.raise_error` nur über diese Abschnitte übersetzen konnte (`backup_map`, `carpet`, `charge`, `ignore_obstacle`, `map_backup`, `map_recovery`, `pause`, `shortcuts`, `start`, `start_washing`, `stop`), wurden je Sprache nach `frontend_title` verschoben.

## Phase D – Abhängigkeiten und Manifest
- [x] 13. Prüfen, welche Requirements noch gebraucht werden (numpy, pycryptodome, python-miio, mini-racer, paho-mqtt), gegen `package_constraints.txt` der aktuellen HA-Version abgleichen, exakt pinnen, wo zulässig, Unnötiges entfernen.
  - Referenz: HA **2026.11.3** (neuestes stabiles Release am 01.12.2026, Python 3.14), `homeassistant/package_constraints.txt`.
  - Unverändert gebraucht: numpy (Karten-Rendering), pycryptodome (Cloud-Protokoll), python-miio (lokales miIO-Protokoll), mini-racer (JS-Kartenoptimierer), paho-mqtt (Dreame-Cloud-Push). Entfernen ließ sich keins.
  - `numpy` (HA: `==2.3.2`) und `paho-mqtt` (HA: `==2.1.0`) bleiben ungepinnt, damit HA die Version vorgibt.
  - Gepinnt: `pycryptodome==4.7.0` (HA-Constraint `>=3.6.6`, API geprüft), `python-miio>=0.5.12` (HA hängt über seine `xiaomi_miio`-Integration selbst an `==0.5.12`, hassfest verlangt deshalb eine Mindestversion statt eines Pins), `mini-racer==0.14.1` (musllinux-Wheels für x86_64 und aarch64 unter cp3.14 vorhanden, kein manylinux-Wheel für 3.14).
  - Von HA bereitgestellt, nicht im Manifest: cryptography, pyopenssl, certifi, Pillow, requests, aiohttp.
- [x] 14. `manifest.json`: `version` → `v2.0.3-fork.1`, `documentation`/`issue_tracker` → dieses Repo, `codeowners` leer. `hacs.json` anpassen (Zip-Release beibehalten oder nicht, siehe Schritt 19).
  - `hacs.json`: `zip_release`/`filename` entfernt. HACS lädt `custom_components/dreame_vacuum` direkt aus dem Release-Tag, so braucht es kein selbstgebautes Zip-Asset und der Inhalt entspricht genau dem geprüften Git-Stand. Name: „Dreame Vacuum (bereinigter Fork)“.
  - `dreame/__init__.py` `VERSION = "v2.0.3"` bleibt (upstream-Semantik für die Options-Migration), nur `manifest.json` trägt `-fork.1`.

## Phase E – Sicherheits-Review
- [x] 15. SECURITY-REVIEW.md: Endpunkte, `requires_auth = False`, eval/exec/compile/importlib/marshal/pickle/Base64/zlib/subprocess/Downloads, MiniRacer (welches JS, Netz-/Dateizugriff), große Blobs in `dreame/resources.py` (bis 11 MB pro Zeile, vermutlich Icons/Kartengrafik), Umgang mit Zugangsdaten.
- [x] 16. Gefundene Credential-Leaks in Logs beheben (eigener Commit), Bewertung und Restrisiken ergänzen.
  - Behoben: signierte Download-URLs mit Zugriffstoken in Logs (Commit „Logs: Zugriffstoken in signierten Cloud-URLs schwärzen“). Passwörter und Tokens selbst wurden nicht geloggt.

## Phase F – Qualitätssicherung
- [x] 17. `compileall`, ruff, Import-Test gegen ein installiertes `homeassistant`-Paket.
  - `compileall`: ok unter Python 3.13 und 3.14.
  - Import-Test: alle 23 Module importieren in einer venv mit `homeassistant==2026.11.3`, Python 3.14.6 und den gepinnten Requirements.
  - ruff: im Repo nicht konfiguriert (upstream auch nicht). Mit den Standardregeln: Fork 1026 Befunde, upstream v2.0.3 1061, also keine neuen. Zwei Befunde sind schon upstream echte Bugs: `dreame/device.py:11132` (F507, %-Format mit 5 Platzhaltern und 4 Werten) und `dreame/map.py:9950` (F634, `if (…,)` immer wahr). Nicht angefasst.
- [x] 18. GitHub Actions: hassfest und HACS-Validierung (Upstream-Workflows anpassen, Issue-Templates zur Karte entfernen).
- [x] 19. Wenn möglich: HA im Docker-Container starten, prüfen, ob die Integration lädt und der Config-Flow erscheint. Sonst klar dokumentieren, dass das nicht ging.
  - Docker war nicht möglich: GHCR-Downloads sind in dieser Umgebung gesperrt, Docker Hub antwortete mit 429 (Ratenbegrenzung).
  - Stattdessen lief **HA 2026.11.3 als echte Instanz aus einer venv** (Python 3.14.6, eigenes Config-Verzeichnis, Integration unter `custom_components/`):
    - Die Integration lädt, der Config-Flow erscheint (`user` → Konto-Typ `dreame`/`mi`/`mova`/`trouver`/`local` → jeweils das richtige Login-Formular).
    - Ein Config-Entry im alten Upstream-Format mit `dvc_key` in den Options führt zu `setup_retry` (Gerät absichtlich nicht erreichbar), nicht zum Absturz. Der Options-Flow öffnet und speichert ohne DVC-Feld.
    - `/dreame_vacuum/frontend.js`, `/api/camera_resources_proxy/…` und `/api/camera_map_obstacle_proxy/…` liefern 404.
    - Im HA-Log kommt „tasshack“ nicht vor.
  - Nicht getestet (kein Gerät, keine Zugangsdaten): Cloud-Login, Gerätesteuerung, Karten-Rendering mit echten Daten.

## Phase G – Doku und Update-Prozess
- [x] 20. FORK.md (Basis, vollständige Änderungsliste, Begründung), README (kurz, HACS, „nicht parallel zum Original“, Streaming-Hinweis), MIGRATION.md, LICENSE (MIT, Tasshack als Urheber).
  - LICENSE unverändert (MIT, „Copyright (c) 2022 Tasshack“). Tasshack wird in README und FORK.md als Urheber genannt.
- [x] 21. `scripts/upstream-review.sh <tag>` mit Warnungen (frontend.py, neue Hosts/URLs, `requires_auth = False`, neue Requirements, Base64-Blobs, Obfuskation); Regeln in CLAUDE.md vervollständigen.
  - Getestet: `--base v2.0.2 v2.0.3` (warnt bei frontend.py, 240-KB-Karten-JS-Blob, Kurzalias-Import) und `--base v1.0.11 v2.0.0` (964 Warnungen, u. a. api.tasshack.com, DVC-Links, neue Views, lovelace; Exit-Code 2).

## Phase G2 – Persönliche Angaben und zweite Durchsicht
- [x] 21a. Persönliche Angaben entfernt: Suffix `-fork.N`, `codeowners` leer, Kontoname nur noch in Repo-URLs (manifest, Installationsanleitung); Session-Links aus der Commit-Historie entfernt.
- [x] 21b. Tote Übersetzungen der entfernten Stream-Entities entfernt.
- [x] 21c. Ungenutzte Hindernisfoto-Rahmenbilder (`MAP_ROBOT_OBSTACLE_*`) entfernt.
- [x] 21d. Upstream-Issue-Link aus Fehlermeldung in `map.py` entfernt.
- [x] 21e. Upstream-Fehler in `DreameVacuumDeviceInfo.__repr__` behoben (TypeError, `token:`-Feld).
- [x] 21f. OTC-Fallback-Log auf Antwort-Schlüssel beschränkt; SECURITY-REVIEW ergänzt.
- [x] 21g. fork-guard prüft zusätzlich Ressourcen-View und Upstream-Issue-Links.
  - Bewusst **nicht** geändert: `map.py:9950` (F634, Tupel im `if` → Raum-Layer werden immer neu gerendert). Ohne das Komma würden Änderungen an `scale`, `dimensions` und `cleaning_sequence` nicht erkannt; reine Performance-Frage, Verhalten bleibt wie upstream.

## Phase H – Veröffentlichung
- [x] 22. 🛑 Repo anlegen bzw. pushen (nach deinem OK).
  - OK erteilt: Repo öffentlich, `main` als Standard-Branch. KI-Hinweis in README, FORK.md, SECURITY-REVIEW.md und Release-Notes.
- [x] 23. 🛑 Tag `v2.0.3-fork.1` und GitHub-Release mit Changelog (nach deinem OK).
- [x] 24. Abschlussbericht.

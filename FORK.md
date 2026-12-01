# FORK.md

Dieses Repository ist ein bereinigter, eigenständig gepflegter Fork von
[Tasshack/dreame-vacuum](https://github.com/Tasshack/dreame-vacuum) (MIT-Lizenz, © 2022 Tasshack).
Urheber der Integration ist **Tasshack**. Dieser Fork entfernt nur Teile und ergänzt keine Funktionen.

> [!CAUTION]
> **Mit KI erstellt, ohne Gewähr.** Die Änderungen dieses Forks (Entfernen von Lizenz-Client, Streaming und
> Hindernisfotos, Log-Schwärzung, Sicherheits-Review, Doku und Skripte) wurden mithilfe von KI (Claude von Anthropic)
> erstellt. Sie wurden nur eingeschränkt getestet, ohne echtes Gerät und ohne echten Cloud-Login, und können Fehler
> enthalten. Das Sicherheits-Review ist **kein** professionelles Audit. Nutzung auf eigene Gefahr; es gilt der
> Gewährleistungsausschluss der MIT-Lizenz. Fehler bitte als Issue melden.

## Upstream-Basis

| | |
|---|---|
| Tag | `v2.0.3` |
| Commit | `fec086caf064f2681e8bcc7be20a0d0ef54f444d` |
| Datum | 03.11.2026 |
| Fork-Version | `v2.0.3-fork.1` |

Die volle Upstream-Historie ist im Repo enthalten (Remote `upstream`), damit spätere Diffs einfach sind.

## Warum

Seit v2.0 enthält die Upstream-Integration die proprietäre, obfuskierte „Dreame Vacuum Card“ samt Lizenz-Client
(`frontend.py`). Der Client schickte einen Gerätefingerabdruck an `api.tasshack.com`, lieferte `/dreame_vacuum/frontend.js`
ohne Anmeldung aus, legte Daten unter einem getarnten Namen in `.storage/` ab und registrierte das Karten-JS automatisch
als Lovelace-Ressource. Ziel dieses Forks ist eine Integration ohne Code von Dritten, der Server außerhalb von
Dreame/Xiaomi kontaktiert, ohne obfuskierten Code, ohne Live-Kamera und ohne ungeschützte HTTP-Endpunkte. Alles andere
bleibt wie upstream.

## Änderungen gegenüber upstream

### Lizenzmodul und Karte (vollständig entfernt)
- `custom_components/dreame_vacuum/frontend.py` gelöscht (Lizenz-Client: Kontakt zu `api.tasshack.com`, AES/ChaCha20-Entschlüsselung des Karten-JS, View `/dreame_vacuum/frontend.js` und eine API-View mit `requires_auth = False`, Lovelace-Ressource, Websocket-Befehle, Speicher `.storage/frontend_user_data_<sha256>`).
- `__init__.py`: optionaler `import_module`-Lader für `frontend.py` sowie die Aufrufe `frontend.setup()`/`frontend.remove()` entfernt.
- `const.py`: `FRONTEND` (ca. 240 KB gzip/Base64, das Karten-JS), `DVC` (PNG-Werbebild) und `CONF_DVC_KEY` entfernt.
- `config_flow.py`: Einrichtungsschritt `dvc` (Lizenzschlüssel, Link auf `dvc.tasshack.com`) und das DVC-Key-Feld in den Optionen entfernt. Der Eintrag wird jetzt direkt nach dem Options-Schritt angelegt.
- `coordinator.py`: Werbe-Benachrichtigung „Dreame Vacuum Card“ entfernt.
- `strings.json`, `translations/*.json` (41 Sprachen): DVC-Texte und die UI-Texte der Karte (`entity_component.frontend_action/config/message`) entfernt. `frontend_title` bleibt, weil Python ihn nutzt. Elf Begriffe, die Fehlermeldungen nur aus den entfernten Abschnitten übersetzen konnten, wurden nach `frontend_title` verschoben.
- `manifest.json`: `after_dependencies: lovelace` entfernt.
- Root-Skript `install` entfernt (lud Releases von Tasshack herunter).
- Alte Config-Entries mit `dvc_key` laufen weiter. Der Key wird ignoriert und bleibt in der Diagnose-Redaktion.

### Live-Kamera-Streaming
In v2.0.3 enthält der Python-Teil keinen echten Stream-Start und kein Relay (laut Upstream-Issue #1933 ist das erst
geplant). Auf Wunsch wurde trotzdem alles Stream-Bezogene entfernt:
- Entities: Sensor `stream_status`, Schalter `streaming_voice_prompt` und `camera_light_brightness_auto`, Zahl `camera_light_brightness`. Ihre Texte in `strings.json` und den Übersetzungen sind ebenfalls entfernt.
- `dreame/device.py`: `call_stream_video_action`, `call_stream_audio_action`, `call_stream_property_action`, `call_stream_action`, `set_camera_light_brightness`, Auswertung des Stream-Status, Stream-Prüfung in `follow_path`.
- `dreame/types.py`: Stream-Aktionen (siid 10001, aiid 1–4), Stream-Properties (`STREAM_*`, `CAMERA_LIGHT_BRIGHTNESS`), Fähigkeits-Flags `STREAM_AGORA/TX/ALI`, `VIDEO_DYNAMIC_VENDOR`, `VIDEO_DURING_CLEANING`, Enum `DreameVacuumStreamStatus`.
- `dreame/protocol.py`: ungenutztes `_stream_key`.
- **Bewusst behalten:** `STREAM_PROPERTY`, nur noch lesend. Daran erkennt upstream `capability.camera_streaming`, und dieses Flag steuert auch Kernfunktionen (Karten-Rendering, Patrouillenfahrt, Personenfolgen). Die camera-Entity der Karte bleibt: Sie zeigt die gerenderte Karte, kein Video.
- **Wichtig:** Das verhindert nur, dass *Home Assistant* einen Stream startet. Die Dreame-/Mova-App und die Cloud können die Kamera weiterhin nutzen.

### KI-Hindernisfotos (entfernt)
- `camera.py`: `CameraObstacleView`, `CameraObstacleHistoryView`, `obstacle_image`, `obstacle_history_image`, `_get_proxy_obstacle_image`, Attribut `obstacle_picture`.
- `dreame/device.py`: `obstacle_image`, `obstacle_history_image`.
- `dreame/map.py`: `get_obstacle_image`, `get_aes_key` (RSA-Schlüsselaustausch mit dem Gerät, nur dafür genutzt), `render_obstacle_image`.
- `dreame/resources.py`: die nur dafür genutzten Rahmenbilder `MAP_ROBOT_OBSTACLE_*`.
- Die Hindernis-Icons auf der Karte und die AI-Schalter am Gerät (Foto-Upload abschaltbar) bleiben.

### Sicherheit
- `CameraResourcesView` (`/api/camera_resources_proxy/{entity_id}`, `requires_auth = False`) entfernt.
- Signierte Cloud-Download-URLs werden vor dem Loggen um ihren Query-String (Zugriffstoken) gekürzt (`redact_url`/`redact_urls` in `dreame/protocol.py`).
- Der Debug-Log beim OTC-Fallback (`dreame/protocol.py`) gibt nur noch die Schlüssel der Antwort aus.
- `dreame/map.py`: Upstream-Issue-Link (mit Zuweisung an den Upstream-Autor) aus einer Fehlermeldung entfernt.
- Details: [SECURITY-REVIEW.md](SECURITY-REVIEW.md).

### Abhängigkeiten, Manifest, HACS
- `manifest.json`: `version` `v2.0.3-fork.1`, `documentation`/`issue_tracker` auf dieses Repo, `codeowners` leer.
- Requirements: `pycryptodome==4.7.0`, `mini-racer==0.14.1` gepinnt. `python-miio>=0.5.12` als Mindestversion, weil HA es selbst festlegt. `numpy` und `paho-mqtt` ungepinnt, weil HA sie festlegt. Entfernt werden konnte keine Abhängigkeit.
- `hacs.json`: ohne `zip_release`. HACS installiert direkt aus dem Release-Tag.
- Domain unverändert `dreame_vacuum`, damit die Entities kompatibel bleiben.

### Behobene Upstream-Fehler
- `DreameVacuumDeviceInfo.__repr__` (`dreame/device.py`): fünf Platzhalter für vier Werte (TypeError) und ein Zugriff auf das nicht vorhandene `mac`. Jetzt `mac_address`, ohne `token:`-Feld.

### Repo
- `.github/workflows`: hassfest, HACS-Validierung und ein Job `fork-guard`, der verhindert, dass entfernte Teile zurückkommen.
- Issue-Templates von upstream durch eine Vorlage für diesen Fork ersetzt.
- Neu: `CLAUDE.md` (Projektregeln), `PLAN.md`, `SECURITY-REVIEW.md`, `MIGRATION.md`, `scripts/upstream-review.sh`.

## Upstream-Updates

Nur über `scripts/upstream-review.sh <neuer-tag>`. Die Regeln dazu stehen in [CLAUDE.md](CLAUDE.md).

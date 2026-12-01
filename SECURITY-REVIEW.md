# Sicherheits-Review

> [!CAUTION]
> **Mit KI erstellt, ohne Gewähr.** Die Änderungen dieses Forks (Entfernen von Lizenz-Client, Streaming und
> Hindernisfotos, Log-Schwärzung, Sicherheits-Review, Doku und Skripte) wurden mithilfe von KI (Claude von Anthropic)
> erstellt. Sie wurden nur eingeschränkt getestet, ohne echtes Gerät und ohne echten Cloud-Login, und können Fehler
> enthalten. Dieses Review ist **kein** professionelles Audit. Nutzung auf eigene Gefahr; es gilt der
> Gewährleistungsausschluss der MIT-Lizenz. Fehler bitte als Issue melden.

| | |
|---|---|
| Stand des Codes | Upstream `v2.0.3` (`fec086caf064f2681e8bcc7be20a0d0ef54f444d`) plus die Änderungen dieses Forks bis `v2.0.3-fork.1` |
| Geprüft | 01.12.2026 |
| Umfang | alles unter `custom_components/dreame_vacuum/` (Python, eingebettete Blobs, Manifest) |
| Methode | Volltextsuche, Lesen der relevanten Stellen, Dekodieren **aller** eingebetteten Base64/zlib-Blobs per AST, ohne Code auszuführen |

Die Zeilennummern beziehen sich auf den Stand dieses Commits. Pfade sind relativ zu `custom_components/dreame_vacuum/`.

---

## 1. Ausgehende Verbindungen

### 1.1 Dreame-Cloud (Konto-Typ „Dreamehome“, auch Mova/Trouver)

| Was | Wo | Ziel |
|---|---|---|
| REST-API (Login, Geräteliste, Befehle, Properties, Dateien) | `dreame/protocol.py:941` `get_api_url` | `https://<land>.iot.dreame.tech:13267` |
| dito für Mova-Konten | `dreame/protocol.py:1196` | `https://<land>.iot.mova-tech.com:13267` |
| dito für Trouver-Konten | `dreame/protocol.py:1200` | `https://<land>.iot.trouver-tech.com:13267` |
| OAuth-Login und Token-Refresh | `dreame/protocol.py:1189` `login` → `…/dreame-auth/oauth/token` | wie REST-API |
| Gerätedatei-Bridge (Karten-/Logdateien) | `dreame/protocol.py:1447` `get_device_file` → `…/file-bridge/user/getDeiviceFile` | wie REST-API |
| MQTT-Push (Gerätestatus in Echtzeit) | `dreame/protocol.py:1135` (Host aus dem Feld `bindDomain` der Geräteinfo), Verbindung `:1151` ff., TLS über `:714` | Host, den die Dreame-Cloud vorgibt (z. B. `10000.mt.<region>.iot.dreame.tech:19973`) |
| Datei-Downloads (Karten) | `dreame/protocol.py:1483` `get_file`, URL von `getDownloadUrl`/`getOss1dDownloadUrl` | signierte Objektspeicher-URL, die die Dreame-Cloud vorgibt |

Die Hostnamen stehen nicht im Klartext, sondern in der zlib/Base64-kodierten Stringtabelle `DREAME_STRINGS` (`dreame/protocol.py:43`). Sie wurde vollständig dekodiert (91 Einträge) und enthält als Hosts nur `.iot.dreame.tech`, `.iot.mova-tech.com` und `.iot.trouver-tech.com`. Der Rest sind API-Pfade, Header-Namen, App-User-Agents, App-Client-Secrets und ein Passwort-Salt.

### 1.2 Xiaomi-Cloud (Konto-Typ „Mi Home“)

| Was | Wo | Ziel |
|---|---|---|
| Login, Schritte 1–3 | `dreame/protocol.py:1877`, `:1905`, `:1974` | `account.xiaomi.com`, `sts.api.io.mi.com` sowie die `location`-URL, die Xiaomi zurückgibt |
| Zwei-Faktor-Code senden/prüfen | `dreame/protocol.py:2032`, `:2143` | `account.xiaomi.com`, Weiterleitung auf `*.sts.api.io.mi.com` (`:2305`) |
| API | `dreame/protocol.py:2619` `get_api_url` | `https://[<land>.]api.io.mi.com/app` |
| Datei-Downloads (Karten) | `dreame/protocol.py:2353` `get_file` | signierte URL, die die Xiaomi-Cloud vorgibt |

### 1.3 Lokales Gerät

| Was | Wo | Ziel |
|---|---|---|
| miIO-Protokoll (lokale Steuerung, nur Konto-Typ „lokal“/Mi Home) | `dreame/protocol.py:104` ff. (`DreameVacuumDeviceProtocol`), Port `:138` | UDP 54321 zur IP des Roboters (eingegeben oder aus der Cloud-Geräteliste) |

### 1.4 Sonstiges

- **Keine** weiteren Hosts, festen IP-Adressen oder MQTT-Broker gefunden.
- Der Upstream-Issue-Link in der Fehlermeldung `dreame/map.py:4106` wurde entfernt. Im Code stehen keine weiteren GitHub-URLs.
- Die eingebetteten Daten wurden vollständig dekodiert: 497 PNG, 2 GIF, 2 TTF-Schriften (`MAP_FONT*`), zwei JSON-Tabellen (`DEVICE_INFO` in `dreame/const.py:732` mit Gerätefähigkeiten, ohne URLs; `DREAME_STRINGS`, s. o.), eine Standardkarte im Valetudo-JSON-Format (`dreame/resources.py:201`, ohne URLs) und das MiniRacer-JavaScript (Abschnitt 4). Nichts davon ist ausführbarer Python-Code.
- **Entfernt** (gegenüber upstream): `api.tasshack.com` sowie die Links auf `dvc.tasshack.com`, `dreame-vacuum-card.tasshack.com` und `dreame-vacuum.tasshack.com` (Doku-Link im Manifest).

**Bewertung:** Wie erwartet gehen ausgehende Verbindungen nur zur Dreame-Cloud (samt den Marken Mova und Trouver), zur Xiaomi-Cloud, zu deren Objektspeichern und zum lokalen Gerät. Nichts ist zu markieren.

---

## 2. HTTP-Views

| View | Wo | Liefert | Authentifizierung |
|---|---|---|---|
| `CameraDataView` `/api/camera_map_data_proxy/{entity_id}` | `camera.py:109` | Kartendaten als JSON bzw. Kartenbild | HA-`CameraView`: Login oder Kamera-Access-Token |
| `CameraHistoryView` `/api/camera_history_map_proxy/{entity_id}` | `camera.py:172` | Karte einer früheren Reinigung oder Patrouille | wie oben |
| `CameraRecoveryView` `/api/camera_recovery_map_proxy/{entity_id}` | `camera.py:209` | Karten-Backup (Bild oder `.mb.tbz2`-Datei) | wie oben |
| `CameraWifiView` `/api/camera_wifi_map_proxy/{entity_id}` | `camera.py:250` | WLAN-Abdeckungskarte | wie oben |

**Keine View mit `requires_auth = False`.**

Entfernt wurden:
- `/dreame_vacuum/frontend.js` und die API-View der Karte aus `frontend.py` (`requires_auth = False`)
- `CameraResourcesView` `/api/camera_resources_proxy/{entity_id}` (`requires_auth = False`, lieferte das Ressourcen-Set der Karte ohne Anmeldung)
- `CameraObstacleView` und `CameraObstacleHistoryView` (Hindernisfotos)

Die URLs mit Kamera-Token stehen in Entity-Attributen. `recorder.py` schließt diese Attribute von der Aufzeichnung aus.

---

## 3. Dynamische Ausführung, Dekodierung, Downloads

| Prüfpunkt | Ergebnis |
|---|---|
| `eval` / `exec` / `compile` (Python) | keine Treffer (`re.compile` in `dreame/map.py:4310`, `dreame/device.py:4170`/`4238` sind Regex) |
| `importlib` / `__import__` | nur `vacuum.py:10`/`:920`: `async_import_module(hass, "homeassistant.components.vacuum")`, fester Modulname aus HA |
| `marshal` / `pickle` | keine |
| `subprocess` / `os.system` / `os.popen` | keine |
| Base64/zlib → **Code** | keiner. Alle Dekodierungen ergeben Bilder, Schriften, JSON-Daten oder Kartendaten (s. 1.4). Einzige Ausnahme ist das JavaScript, s. Abschnitt 4 |
| Base64/zlib → Daten | `dreame/protocol.py:1194` (`DREAME_STRINGS`), `dreame/device.py:655` und `config_flow.py:722` (`DEVICE_INFO`), `dreame/map.py` (Icons, Schriften, Standardkarte), `dreame/protocol.py:877/879` (gzip/deflate-Antworten), `dreame/map.py:4099` (Kartendaten vom Gerät) |
| Entschlüsselung | nur Protokolldaten: AES/ChaCha20 im eigenen TLS-Client (`dreame/protocol.py`), RC4 für die Xiaomi-API (`:2679`/`:2697`), AES für Kartendaten (`dreame/map.py:4088` ff.). Kein entschlüsselter Inhalt wird ausgeführt |
| Downloads zur Laufzeit | nur Kartendateien von Dreame/Xiaomi (`get_file`). Sie werden als Daten geparst, nicht ausgeführt |
| Hashes über eigene Dateien (Integritäts- oder DRM-Prüfung) | keine. `hashlib` wird nur für Protokoll-Signaturen, Passwort-Hashes und Map-Keys genutzt |
| Dateisystem | nur Lesen der eigenen Übersetzungen (`coordinator.py:285`) |

---

## 4. MiniRacer (JavaScript)

- **Wo:** `dreame/map.py:13788–13790` erzeugt einen `MiniRacer()`-Kontext und führt `MAP_OPTIMIZER_JS` (`dreame/resources.py:203`) aus. `dreame/map.py:13830` ruft danach `optimize(...)` auf.
- **Welches JS:** 13.346 Byte, minifiziert, eine Funktion `optimize(f, r, e, o, n)`. Sie arbeitet ausschließlich auf übergebenen Pixel-Arrays (Flood-Fill und Glättung der Raumgrenzen beim Karten-Rendering).
- **Netz- oder Dateizugriff:** Im JS kommen `fetch`, `XMLHttpRequest`, `WebSocket`, `require`, `import`, `process`, `eval`, `Function(`, `setTimeout`, `http` **nicht** vor. MiniRacer ist eine nackte V8-Isolate ohne Node- oder Browser-APIs: Ohne Brücke aus Python heraus gibt es weder Netz- noch Dateisystemzugriff, und eine solche Brücke wird hier nicht eingerichtet.
- **Bewertung:** unbedenklich. Das JS liegt fest im Repo und wird nicht nachgeladen.

---

## 5. Zugangsdaten

### Speicherung
- Benutzername, Passwort, Gerätetoken (`token`), Refresh-Token (`auth_key`), Land und Geräte-ID liegen im HA-Config-Entry (`config_flow.py:633–640`), also im Klartext in `.storage/core.config_entries`. Das ist HA-Standard.
- Der Refresh-Token wird bei Änderung zurückgeschrieben (`coordinator.py:710–713`).

### Übertragung
- **Dreame:** Das Passwort geht nur als `md5(passwort + salt)` an `…/dreame-auth/oauth/token` (`dreame/protocol.py:1230`), über TLS. Danach wird der Refresh-Token verwendet.
- **Xiaomi:** Das Passwort geht nur als `MD5(passwort).upper()` an `account.xiaomi.com/pass/serviceLoginAuth2` (`dreame/protocol.py:1909`), über HTTPS (`requests`, Zertifikatsprüfung aktiv).
- **MQTT:** Benutzername ist die Dreame-UID, Passwort das kurzlebige Access-Token (`dreame/protocol.py:1058`).
- Kein Zugangsdatum geht an Dritte.

### Logging
- Passwort, Gerätetoken, Access- und Refresh-Token werden auf **keinem** Log-Level ausgegeben (alle `LOGGER`-Aufrufe geprüft).
- **Behoben:** Signierte Download-URLs (Dreame/Xiaomi-Objektspeicher) mit temporären Zugriffstoken im Query-String wurden auf info/warning/debug geloggt (`dreame/map.py:579`, `:583`, `:1279`, `dreame/protocol.py:1499`, `:2362`, `:2370`, `:2385`). Neue Helfer `redact_url`/`redact_urls` (`dreame/protocol.py:70` ff.) ersetzen den Query-String jetzt durch `<redacted>`.
- Fehlgeschlagene Logins loggen die Fehlerantwort des Servers (`dreame/protocol.py:1262/1266`). Sie enthält keine Zugangsdaten.
- **Vorsorglich:** Der Debug-Log beim OTC-Fallback (`dreame/protocol.py:1350`) gibt nur noch die Schlüssel der Antwort aus, nicht mehr die ganze Antwort von `devOTCInfo`.
- **Behoben (Upstream-Fehler):** `DreameVacuumDeviceInfo.__repr__` (`dreame/device.py:11132`) warf einen TypeError und hatte ein `token:`-Feld. Das Feld ist jetzt entfernt.
- Nicht unterstützte Geräte werden vor dem Loggen um IDs, MAC, UID und Namen bereinigt (`dreame/protocol.py:1297–1321`).
- Die Diagnose-Downloads filtern `password`, `token`, `auth_key`, `username`, `did`, `mac`, `host`, `dvc_key` und mehr heraus (`diagnostics.py:30`).

---

## 6. Eigener TLS-Client

Für die Dreame-Cloud nutzt die Integration **nicht** Pythons `ssl`, sondern eine eigene Implementierung des TLS-1.2/1.3-Handshakes (`dreame/protocol.py:157` ff., `DreameTLSSocket`). Vermutlich soll damit der TLS-Fingerabdruck der offiziellen App nachgebildet werden.

- **HTTPS (REST-API, Downloads):** Die Zertifikatskette wird gegen den certifi-Truststore **mit Hostnamenprüfung** verifiziert (`:221`, `PolicyBuilder…build_server_verifier`). Die Server-Signatur (`_verify_signature`) und `Finished` werden geprüft.
- **MQTT:** Zuerst wird gegen eine eingebettete private Root-CA geprüft (`DREAME_CLIENT_ROOT_CA`, `:46`, selbstsigniert mit dem Namen „GlobalSign Root CA“, gültig bis 2969; es ist **nicht** das echte GlobalSign-Root). Auf diesem Pfad gibt es **keine Hostnamenprüfung** (`:196–204`). Scheitert sie, folgt die normale Prüfung mit Hostname.

---

## 7. Bewertung und Restrisiken

**Gesamtbewertung:** Nach den Änderungen dieses Forks fand ich keinen Code, der Server des Upstream-Autors kontaktiert, Code nachlädt oder dynamisch ausführt, eigene Dateien prüft, Werbung anzeigt oder einen Kamera-Stream startet. Die verbleibenden Netzwerkziele sind genau die, die für eine Cloud-Integration eines Dreame-Saugroboters nötig sind.

**Restrisiken, in Klartext:**

1. **Deine Daten gehen an Dreame bzw. Xiaomi.** Das gilt für Karten, Gerätestatus und Zugangsdaten (gehasht). Das ist das Wesen einer Cloud-Integration und mit der App identisch.
2. **Die Integration gibt sich als offizielle App aus.** Sie nutzt App-User-Agents, App-Client-Secrets und einen aus dem Benutzernamen abgeleiteten Pseudo-Fingerabdruck (`dreame/protocol.py:946–968`) und bildet den TLS-Fingerabdruck nach. Dreame könnte das als Verstoß gegen die Nutzungsbedingungen werten und Konten sperren. Das ist unverändert upstream so.
3. **Selbstgeschriebenes TLS** ist fehleranfälliger als OpenSSL. Ich habe die Zertifikatsprüfung gelesen, aber keinen kryptografischen Audit gemacht. Beim MQTT-Pfad fehlt die Hostnamenprüfung gegen die private Dreame-CA: Wer ein von dieser CA signiertes Zertifikat hat, könnte sich gegenüber HA als Dreame-MQTT-Broker ausgeben. Nötig wäre dafür eine Position im Netzwerkpfad.
4. **Zugangsdaten liegen im Klartext** in `.storage/core.config_entries` (HA-Standard). Außerdem setzt der Config-Flow das gespeicherte Passwort als Vorbelegung in Formulare ein (`config_flow.py:736`, `:744`, `:765`). Es geht also an den Browser eines eingeloggten HA-Admins.
5. **App und Cloud können weiterhin streamen.** Dieser Fork verhindert nur, dass **Home Assistant** einen Kamera-Stream startet oder weiterleitet. Die Dreame-/Mova-App und die Cloud können die Kamera unabhängig davon jederzeit nutzen. Abhilfe gibt es nur am Gerät bzw. in der App (Kamera, PIN, KI-Funktionen, Foto-Upload abschalten).
6. **Drittbibliotheken:** python-miio (seit 2022 ohne neues Release), paho-mqtt, pycryptodome, mini-racer (V8) und numpy laufen mit den Rechten von HA. Gepinnte Versionen siehe `manifest.json`.
7. **Upstream-Updates** können das alles wieder ändern. Deshalb laufen Updates nur über `scripts/upstream-review.sh` (s. `CLAUDE.md`).

# PLAN – bereinigter Fork von Tasshack/dreame-vacuum

Basis: **v2.0.3**, Commit `fec086caf064f2681e8bcc7be20a0d0ef54f444d` (03.11.2026).
Geprüft am 01.12.2026: Das ist das neueste stabile Release, und upstream `master` steht auf genau diesem Commit.

Regel: ein Commit pro Schritt, erledigte Schritte hier abhaken.
🛑 = vorher anhalten und nachfragen.

## Phase A – Basis
- [x] 1. Branch auf `v2.0.3` setzen (volle Upstream-Historie, Remote `upstream`), PLAN.md und CLAUDE.md (Projektregeln) hinzufügen.
- [x] 2. Klären, ob HACS private Custom Repositories unterstützt; Ergebnis in PLAN.md festhalten.
  - Ergebnis: **HACS unterstützt keine privaten Repos** („Private GitHub repositories can not be used with HACS at all.“, hacs/documentation `source/docs/faq/private_repositories.md`, Stand 17.10.2026).
  - `CharonEJ/dreame-connect` ist derzeit **privat** und muss vor der HACS-Installation öffentlich werden (Teil von Schritt 22, 🛑).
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
- [ ] 9. Bestandsaufnahme Streaming (Upstream-Issue #1933): `camera.py`, `coordinator.py`, `dreame/device.py`, `dreame/protocol.py`, Services. Liste der Funde. 🛑, wenn etwas auch von Kernfunktionen genutzt wird.
- [ ] 10. Stream-Relay, Stream-Entities/-Views und Stream-Services in HA-Schicht entfernen (camera-Entity der Karte bleibt).
- [ ] 11. Stream-Start, Protokoll- und API-Aufrufe in `dreame/` entfernen, nicht mehr benötigte Abhängigkeiten notieren.
- [ ] 12. KI-Hindernisfotos: Liste, welcher Code sie abruft und anzeigt. 🛑 Du entscheidest, ich ändere hier nichts.

## Phase D – Abhängigkeiten und Manifest
- [ ] 13. Prüfen, welche Requirements noch gebraucht werden (numpy, pycryptodome, python-miio, mini-racer, paho-mqtt), gegen `package_constraints.txt` der aktuellen HA-Version abgleichen, exakt pinnen, wo zulässig, Unnötiges entfernen.
- [ ] 14. `manifest.json`: `version` → `v2.0.3-ju.1`, `documentation`/`issue_tracker`/`codeowners` → eigenes Repo. `hacs.json` anpassen (Zip-Release beibehalten oder nicht, siehe Schritt 19).

## Phase E – Sicherheits-Review
- [ ] 15. SECURITY-REVIEW.md: Endpunkte, `requires_auth = False`, eval/exec/compile/importlib/marshal/pickle/Base64/zlib/subprocess/Downloads, MiniRacer (welches JS, Netz-/Dateizugriff), große Blobs in `dreame/resources.py` (bis 11 MB pro Zeile, vermutlich Icons/Kartengrafik), Umgang mit Zugangsdaten.
- [ ] 16. Gefundene Credential-Leaks in Logs beheben (eigener Commit), Bewertung und Restrisiken ergänzen.

## Phase F – Qualitätssicherung
- [ ] 17. `compileall`, ruff, Import-Test gegen ein installiertes `homeassistant`-Paket.
- [ ] 18. GitHub Actions: hassfest und HACS-Validierung (Upstream-Workflows anpassen, Issue-Templates zur Karte entfernen).
- [ ] 19. Wenn möglich: HA im Docker-Container starten, prüfen, ob die Integration lädt und der Config-Flow erscheint. Sonst klar dokumentieren, dass das nicht ging.

## Phase G – Doku und Update-Prozess
- [ ] 20. FORK.md (Basis, vollständige Änderungsliste, Begründung), README (kurz, HACS, „nicht parallel zum Original“, Streaming-Hinweis), MIGRATION.md, LICENSE (MIT, Tasshack als Urheber).
- [ ] 21. `scripts/upstream-review.sh <tag>` mit Warnungen (frontend.py, neue Hosts/URLs, `requires_auth = False`, neue Requirements, Base64-Blobs, Obfuskation); Regeln in CLAUDE.md vervollständigen.

## Phase H – Veröffentlichung
- [ ] 22. 🛑 Repo anlegen bzw. pushen (nach deinem OK).
- [ ] 23. 🛑 Tag `v2.0.3-ju.1` und GitHub-Release mit Changelog (nach deinem OK).
- [ ] 24. Abschlussbericht.

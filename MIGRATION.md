# Umstieg von Tasshack/dreame-vacuum auf diesen Fork

Dauer: etwa 15 Minuten. Danach musst du den Roboter neu einrichten. Räume, Karten und Zeitpläne liegen auf dem Gerät
bzw. in der Dreame-Cloud und bleiben erhalten.

> **Vorher:** Notiere dir die Entity-IDs, die du in Automationen, Skripten und Dashboards nutzt (z. B. `vacuum.xyz`).
> Mit derselben Domain und demselben Gerät bekommen die Entities normalerweise wieder dieselben IDs. Prüfen lohnt sich
> trotzdem.

## 1. Original in HACS entfernen
HACS → **Dreame Vacuum** → **⋮** → **Entfernen**.
Steht dort noch das Repository `Tasshack/dreame-vacuum` unter „Benutzerdefinierte Repositories“, entferne es ebenfalls.

## 2. Integrationseintrag löschen
**Einstellungen → Geräte & Dienste → Dreame Vacuum → ⋮ → Löschen** (bei mehreren Robotern für jeden Eintrag).

## 3. Verwaiste Lovelace-Ressource entfernen
**Einstellungen → Dashboards → ⋮ (oben rechts) → Ressourcen**.
Lösche jeden Eintrag, dessen URL mit `/dreame_vacuum/` beginnt (z. B. `/dreame_vacuum/frontend.js?v=…`).
Siehst du den Menüpunkt „Ressourcen“ nicht: unter deinem Profil den **Erweiterten Modus** einschalten.

Karten vom Typ `custom:dreame-vacuum-card` in deinen Dashboards funktionieren danach nicht mehr. Ersetze sie z. B.
durch eine **Picture-Entity-Card** mit der camera-Entity des Roboters plus Buttons/Entities-Card.

## 4. Browser-Cache leeren
In jedem Browser und in der Companion-App, die dein Dashboard öffnet:
- Browser: harter Reload (`Strg`+`Umschalt`+`R` bzw. `Cmd`+`Umschalt`+`R`) oder die Website-Daten für deine HA-Adresse löschen
- Companion-App: **Einstellungen → Companion-App → Fehlerbehebung → Frontend-Cache zurücksetzen** (bzw. App-Cache leeren)

## 5. Home Assistant neu starten
**Einstellungen → System → ⏻ → Home Assistant neu starten**.

## 6. Optional: Speicherdatei des Lizenz-Clients löschen
Der Lizenz-Client der Original-Integration hat eine Datei unter einem unauffälligen Namen angelegt:
`/config/.storage/frontend_user_data_<64 Hex-Zeichen>`, mit **Unterstrich** nach `frontend`.
HAs eigene Dateien heißen `frontend.user_data_…`, mit **Punkt**. Die nicht anfassen!

Wenn du Dateizugriff hast (Samba- oder SSH-Add-on): HA stoppen, nur die Datei mit Unterstrich und 64 Hex-Zeichen
löschen, HA starten. Lässt du sie liegen, schadet das nicht. Sie wird nur nicht mehr benutzt.

## 7. Fork installieren
Siehe [README.md](README.md#installation-über-hacs): Custom Repository `https://github.com/CharonEJ/dreame-connect`,
Typ **Integration**, Version `v2.0.3-fork.1` herunterladen, **HA neu starten**.

## 8. Neu einrichten
**Einstellungen → Geräte & Dienste → Integration hinzufügen → Dreame Vacuum**, Konto-Typ wählen, anmelden, Gerät
auswählen. Prüfe danach deine Automationen, Skripte und Dashboards auf geänderte Entity-IDs.

Nicht mehr vorhanden: die Entities „Stream-Status“, „Sprachhinweis beim Streamen“ und „Kameralicht-Helligkeit“
(auto/Wert) sowie das Attribut `obstacle_picture` der camera-Entity.

## 9. Dreame-Passwort ändern
Der Original-Code hatte Zugriff auf deine Zugangsdaten. Es gibt keinen Hinweis, dass er sie weitergegeben hat, aber
sicher ist sicher:
1. In der Dreamehome-App (bzw. MovaHome oder Xiaomi Home) das **Passwort ändern**.
2. In HA meldet die Integration danach einen Anmeldefehler („Erneute Authentifizierung erforderlich“):
   **Einstellungen → Geräte & Dienste → Dreame Vacuum → Erneut konfigurieren** und das neue Passwort eintragen.
   Erscheint die Aufforderung nicht sofort: **⋮ → Neu laden**. Das neue Passwort gleich in Schritt 8 zu verwenden,
   geht natürlich auch.
3. Hast du das alte Passwort auch anderswo benutzt, ändere es dort ebenfalls.

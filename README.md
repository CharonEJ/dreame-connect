# Dreame Vacuum (bereinigter Fork)

Home-Assistant-Integration für Dreame-, Mova-, Trouver- und Mijia-Saugroboter: Steuerung, Räume, Karte als
camera-Entity, Sensoren, Verbrauchsmaterial. Konfiguration über ein Dreamehome-, MovaHome- oder Xiaomi-Konto oder
lokal.

Das ist ein Fork von [Tasshack/dreame-vacuum](https://github.com/Tasshack/dreame-vacuum) `v2.0.3` (MIT, © Tasshack).
Entfernt wurden die proprietäre Dreame Vacuum Card samt Lizenz-Client, das Live-Kamera-Streaming, die
KI-Hindernisfotos und ein ungeschützter HTTP-Endpunkt. Alle Änderungen und Gründe stehen in [FORK.md](FORK.md), die
Prüfung in [SECURITY-REVIEW.md](SECURITY-REVIEW.md).

> [!WARNING]
> **Nicht parallel zur Original-Integration installieren.** Beide nutzen die Domain `dreame_vacuum`.
> Umstieg: siehe [MIGRATION.md](MIGRATION.md).

> [!CAUTION]
> **Mit KI erstellt, ohne Gewähr.** Die Änderungen dieses Forks (Entfernen von Lizenz-Client, Streaming und
> Hindernisfotos, Log-Schwärzung, Sicherheits-Review, Doku und Skripte) wurden mithilfe von KI (Claude von Anthropic)
> erstellt. Sie wurden nur eingeschränkt getestet, ohne echtes Gerät und ohne echten Cloud-Login, und können Fehler
> enthalten. Das Sicherheits-Review ist **kein** professionelles Audit. Nutzung auf eigene Gefahr; es gilt der
> Gewährleistungsausschluss der MIT-Lizenz. Fehler bitte als Issue melden.

## Installation über HACS

1. HACS → oben rechts **⋮** → **Benutzerdefinierte Repositories**
2. Repository: `https://github.com/CharonEJ/dreame-connect`, Typ: **Integration** → **Hinzufügen**
3. „Dreame Vacuum (bereinigter Fork)“ öffnen → **Herunterladen** → Version `v2.0.3-fork.1` wählen
4. Home Assistant neu starten
5. **Einstellungen → Geräte & Dienste → Integration hinzufügen → Dreame Vacuum**

## Hinweise

- **Kamera:** Dieser Fork verhindert nur, dass Home Assistant einen Kamera-Stream startet. Die Dreame-/Mova-App und die
  Cloud können die Kamera weiterhin nutzen. Abschalten lässt sich das nur am Gerät bzw. in der App.
- **Karte im Dashboard:** Die camera-Entity liefert die gerenderte Karte als Bild, z. B. für eine Picture-Entity-Card.
  Einen interaktiven Karteneditor gibt es ohne die proprietäre Karte nicht.
- **Dokumentation** zu Konfiguration, Entities und Services: [Upstream-Doku](https://dreame-vacuum.tasshack.com/).
  Kapitel zur Dreame Vacuum Card, zu Live-Video und zu Hindernisfotos gelten hier nicht.
- **Neue Gerätemodelle** kommen über Upstream-Updates. Die werden geprüft übernommen (siehe `CLAUDE.md`).

## Lizenz

MIT, siehe [LICENSE](LICENSE). Copyright © 2022 Tasshack.

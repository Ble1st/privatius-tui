# privatius-tui

Host-Verwaltung der privatius-hermes-Installation auf `privatius-aicore` (AlmaLinux 10, SELinux enforcing):
das zentrale Menü **`privatius`** (TUI, whiptail) und alle root-Skripte, systemd-Units und Härtungsdateien, die den
KI-Agenten [Hermes](https://github.com/NousResearch/hermes-agent) und seine Gateways betreiben, überwachen und
begrenzen.

Zugehörige Repos:
- [hermes-gateways](https://github.com/Ble1st/hermes-gateways) — Gateways (Web, TrueNAS/SSH, Pentest,
  Terminal-Sandbox, GroupAlarm, Telefon) und die Hermes-Seite (Plugins inkl. `privatius-guard`, Konfiguration, Skills)
- [llm-gateway](https://github.com/Ble1st/llm-gateway) — llmproxy (einziger Weg zum Modell)
- [notification-gateway](https://github.com/Ble1st/notification-gateway) — Signal/Mail-Kanal

Alle Dateien liegen unter `container-stack/` mit ihrem Zielpfad auf dem Server; **`container-stack/INHALT.md`** listet
jede Datei mit Kurzbeschreibung. Private Angaben sind durch Platzhalter ersetzt (`<BESITZER_NUMMER>`, `<SERVER_IP>`,
`<AICORE_NETBIRD_IP>`, `<REGION>` …; Nutzer `besitzer` = uid 1000). Der Stand wird aus dem privaten
Installations-Repo mit einem Abgleich-Skript erzeugt (gleiche Dateien, Platzhalter statt privater Werte).

## Aufbau in einem Satz

Jeder Dienst läuft rootless unter eigenem Nutzer (hermes 993, webgw 991, extgw 990, pbackup 989, galarm 987,
telefon 986, voicebr 985, pentest 984, sandbox 983); ausgehender Verkehr ist je uid per nftables auf eine
Positivliste begrenzt; Hermes erreicht alles Äußere nur über Unix-Sockets der Gateways (Peer-uid geprüft), und alles
mit Folgen braucht einen Code, den nur der Besitzer per Signal bekommt.

## Menü und Werkzeuge (`/usr/local/sbin`)

| Werkzeug | Zweck |
|---|---|
| `privatius` | Menü für alles Folgende: Zustand, Dienste, Logs, Backup, Telefon/Alarm, Server, Pentest, Wartung, Images |
| `privatius-stack` | ganzen Container-Stack anzeigen, starten, stoppen, neu starten |
| `privatius-health` | Überwachung (Dienste, Platte, RAM, SSH-Anmeldungen, Backup-Alter, Meldungs-Spools) → Signal, Mail als Rückfall |
| `privatius-sonntag` | Sonntagscheck: Selbsttest aller Hermes-Wege (42 Prüfungen) + Update-Bericht |
| `privatius-autoupdate` | sonntags Images aktualisieren; Regressionstest vorher/nachher, echter Chat-Test, automatischer Rückweg |
| `privatius-backup` | restic → rest-server (NAS über NetBird), sonntags Rücksicherungstest |
| `privatius-seal` | Notaus/Ruhemodus-Dateien sofort root-eigen machen (Path-Unit) — Hermes kann sie anlegen, nie löschen |
| `privatius-egress`, `privatius-alarm-egress` | Egress-Positivlisten (nftables, je uid) |
| `privatius-skill` | Skill-Vorschläge von Hermes: Inhalt + Code per Signal, `/skillok <code>` übernimmt |
| `privatius-pip` | Python-Pakete für die Sandbox: PyPI-Eckdaten + Code per Signal, `/pipok` lädt nur Wheels |
| `privatius-cronwacht` | jede Änderung an Hermes' Zeitplänen prüfen; Regelverstoß → anhalten + Alarm |
| `privatius-anruf` | Hermes ruft den Besitzer an (Grenzen, Nachtruhe, Notaus von root geprüft) |
| `privatius-muell` | Abfuhrtermine holen, Erinnerung per Signal, Datei für Hermes |
| `privatius-alarm`, `privatius-telefon` | GroupAlarm und Telefon (Asterisk, Sprachbrücke) einrichten/prüfen |
| `privatius-extgw-ssh`, `privatius-remote*` | Fremdserver für das ext-gateway anbinden (Zwangsbefehl, nur feste Aktionen) |
| `privatius-pentest` | pentest-gateway verwalten (nur eigene, freigegebene Ziele) |
| `/usr/local/bin/git` | **git-Schutz** im gemeinsamen Arbeitsordner (siehe unten) |

## Sicherheitsmodell (Kurzfassung)

- **Freigaben per Code**: Server-Aktionen, Pentests, Skill-Übernahmen, Python-Pakete, Ende des Ruhemodus — Hermes
  stellt nur einen Antrag; der Code geht direkt (nicht über Hermes) per Signal an den Besitzer. Codes am Anfang der
  Nachricht (der Signal-Broker kürzt auf 2000 Zeichen), Fehlversuche führen zur Sperre.
- **Notaus / Ruhemodus**: Dateien in `run/killswitch` bzw. `run/guard`; `privatius-seal` macht sie sofort root-eigen.
  Notaus sperrt den llmproxy, Ruhemodus lässt nur Auskünfte zu; beide halten auch laufende Terminal-Sandboxen an.
- **Terminal nur in der Sandbox**: eigener Nutzer, `--network=none`, cap-drop, eigenes SELinux-Modul für den Socket;
  Datei-Werkzeuge laufen ebenfalls dort.
- **Gemeinsamer Arbeitsordner** `/home/besitzer/hermes` (= `/arbeit` für Hermes): zwei bindfs-Ansichten
  (`privatius-arbeit-*.service`), alles auf der Platte gehört dem Besitzer, nosuid, kein setuid. Weil der Besitzer
  sudo hat, prüft `/usr/local/bin/git` dort jede Repo-Konfiguration gegen eine Positivliste und schaltet Hooks ab
  (sonst könnte der Agent über `.git/config`/Hooks Code als Besitzer ausführen).
- **Zeitpläne**: Guard prüft Änderungen über das Werkzeug, `privatius-cronwacht` jede Änderung an der Datei.
- **Sonntagskette**: 06:00 Rücksicherungstest, 08:00 Müll, 08:30 Auto-Update, 09:30 Sonntagscheck, 10:00 Wochenbericht.

## Units und Härtung

- `container-stack/etc/systemd/system/` — Dienste, Timer und Path-Units (Spools, Freigaben, Wache, bindfs).
- `container-stack/etc/containers/...` liegen im Repo hermes-gateways (Quadlets der Gateways).
- `container-stack/etc/ssh/`, `etc/sudoers.d/`, `etc/sysctl.d/`, `etc/privatius/backup.nft` — Härtung.

## Hinweis

Dies ist eine konkrete Installation, kein Installationspaket: Pfade, uids und Abläufe sind auf diesen Server
zugeschnitten. Die Skripte sind als Vorlage und zur Nachvollziehbarkeit veröffentlicht.

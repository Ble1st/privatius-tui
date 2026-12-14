# Inhalt von `container-stack/` (aktueller Stand, Container-Betrieb)

Host-Verwaltung: Menü `privatius`, alle root-Skripte (Überwachung, Backup, Sonntagscheck, Auto-Update, Notaus/Siegel, Freigaben für Skills/Pakete, Zeitplan-Wache, Anruf, Müll, Egress), git-Schutz, systemd-Units, Host-Firewall und Härtung.

Pfade entsprechen dem Ziel auf dem Server (`container-stack/usr/local/sbin/x` -> `/usr/local/sbin/x`,
`home/hermes/...` = Home des rootless-Nutzers hermes). Private Angaben sind durch Platzhalter in
spitzen Klammern ersetzt (`<BESITZER_NUMMER>`, `<SERVER_IP>`, …); Nutzer `besitzer` = uid 1000.
Automatisch erzeugt von `tools/oeffentlich-abgleich.py` im privaten Repo.

| Datei | Zweck (aus dem Dateikopf) |
|---|---|
| `etc/privatius/anruf.json` | aktiv": true, |
| `etc/privatius/autoupdate.json` | aktiv": true, |
| `etc/privatius/backup.nft` | 2026-12-04: Egress fuer Backup (Benutzer pbackup): nur TrueNAS rest-server ueber NetBird |
| `etc/privatius/health.json` | disk_warn": 85, |
| `etc/ssh/sshd_config.d/00-privatius-hardening.conf` | 2026-11-30: nur noch Schluessel-Login (root: besitzer@toosmal4you + claude-agent-root@privatius-aicore) |
| `etc/sudoers.d/50-privatius-path` | 2026-12-06 privatius: /usr/local/sbin und /usr/local/bin auch mit sudo finden (privatius-stack, privatius-backup, ...) |
| `etc/sysctl.d/90-privatius-swap.conf` | privatius 2026-12-14: Swap nur als Puffer, RAM bevorzugen |
| `etc/systemd/system/brain-sleep.service` | privatius-brain Nachtlauf (Tagebuch, Fakten, Vergessen) |
| `etc/systemd/system/brain-sleep.timer` | privatius-brain Nachtlauf 03:30 |
| `etc/systemd/system/cockpit.socket.d/listen.conf` | ListenStream= |
| `etc/systemd/system/privatius-alarm-egress-refresh.service` | privatius: IPs fuer GroupAlarm/sipload neu aufloesen |
| `etc/systemd/system/privatius-alarm-egress-refresh.timer` | privatius: GroupAlarm/sipload-IPs alle 30 min auffrischen |
| `etc/systemd/system/privatius-alarm-egress.service` | privatius: Egress-Regeln fuer groupalarm-gateway (galarm) Asterisk/telefon (telefon) und sprachbruecke (voicebr) |
| `etc/systemd/system/privatius-anruf.path` | privatius: Anruf-Anfragen von Hermes (Hermes ruft den Besitzer an) |
| `etc/systemd/system/privatius-anruf.service` | privatius: Anruf-Anfragen prüfen und Anruf anlegen (feste Nummer, Grenzen) |
| `etc/systemd/system/privatius-arbeit-hermes.service` | privatius: Arbeitsordner /home/besitzer/hermes als Ansicht für hermes (bindfs, Dateien gehören besitzer) |
| `etc/systemd/system/privatius-arbeit-sandbox.service` | privatius: Arbeitsordner /home/besitzer/hermes als Ansicht für sandbox (bindfs, Dateien gehören besitzer) |
| `etc/systemd/system/privatius-autoupdate.service` | privatius: Auto-Update der Container-Images mit Prüfung und automatischem Rückweg |
| `etc/systemd/system/privatius-autoupdate.timer` | privatius: Auto-Update sonntags 08:30 (vor dem Sonntagscheck 09:30) |
| `etc/systemd/system/privatius-backup-egress.service` | privatius: Egress-Regeln fuer das Backup (Benutzer pbackup) |
| `etc/systemd/system/privatius-backup.service` | privatius: Backup (restic -> TrueNAS rest-server ueber NetBird) |
| `etc/systemd/system/privatius-backup.timer` | privatius: Backup taeglich 03:15 |
| `etc/systemd/system/privatius-bericht.service` | privatius-health: taeglicher Lagebericht per Signal |
| `etc/systemd/system/privatius-bericht.timer` | privatius Lagebericht 08:00 |
| `etc/systemd/system/privatius-cronwacht.path` | privatius: Zeitplan-Wache (jede Änderung an Hermes' cron/jobs.json prüfen) |
| `etc/systemd/system/privatius-cronwacht.service` | privatius: Zeitplan-Wache — Regelverstöße anhalten, Änderungen melden |
| `etc/systemd/system/privatius-dav.service` | privatius DAV-Weiterleitung zu Radicale (127.0.0.1:5232) |
| `etc/systemd/system/privatius-dav.socket` | 2026-12-04: CalDAV/CardDAV (Radicale) nur ueber NetBird (wt0, Zone trusted), nicht aus dem Internet |
| `etc/systemd/system/privatius-egress-refresh.service` | privatius: Egress-Positivliste - Hostnamen neu aufloesen |
| `etc/systemd/system/privatius-egress-refresh.timer` | privatius: Egress-Positivliste alle 10 Minuten aktualisieren |
| `etc/systemd/system/privatius-egress.service` | privatius: Egress-Positivliste fuer den hermes-Container-Stack (nftables) |
| `etc/systemd/system/privatius-extgw-egress.service` | privatius: Egress-Regeln fuer den ext-gateway-Container (Benutzer extgw) |
| `etc/systemd/system/privatius-health.service` | privatius-health: Ueberwachung mit Meldung per Signal |
| `etc/systemd/system/privatius-health.timer` | privatius-health alle 5 Minuten |
| `etc/systemd/system/privatius-muell-abrufen.service` | privatius: Abfuhrtermine Abfallbetrieb <REGION> holen (sonntags 08:00) |
| `etc/systemd/system/privatius-muell-abrufen.timer` | privatius: Abfuhrtermine Abfallbetrieb <REGION> holen (sonntags 08:00) |
| `etc/systemd/system/privatius-muell-erinnern.service` | privatius: Müll-Erinnerung am Vorabend (täglich 18:00) |
| `etc/systemd/system/privatius-muell-erinnern.timer` | privatius: Müll-Erinnerung am Vorabend (täglich 18:00) |
| `etc/systemd/system/privatius-neustart.service` | privatius-health: geplanter Neustart nach Updates (nur wenn in health.json aktiviert) |
| `etc/systemd/system/privatius-neustart.timer` | privatius geplanter Neustart nach Updates, täglich 04:30 (wirkt nur an den Tagen aus health.json) |
| `etc/systemd/system/privatius-pentest-egress.service` | privatius: Egress-Regeln für den pentest-gateway-Container (Benutzer pentest) |
| `etc/systemd/system/privatius-pip.path` | privatius: Python-Paket-Anträge und Freigaben von Hermes |
| `etc/systemd/system/privatius-pip.service` | privatius: Paket-Anträge prüfen (PyPI), Besitzer per Signal fragen |
| `etc/systemd/system/privatius-restoretest.service` | privatius: Ruecksicherungstest (neuester Snapshot komplett, pruefen, danach loeschen) |
| `etc/systemd/system/privatius-restoretest.timer` | privatius: Ruecksicherungstest sonntags 06:00 |
| `etc/systemd/system/privatius-sandbox-egress.service` | privatius: Egress-Sperre für den Benutzer sandbox (Hermes-Terminal-Sandbox) |
| `etc/systemd/system/privatius-sandbox-gateway.service` | privatius sandbox-gateway (Hermes-Terminal in Wegwerf-Containern ohne Netz; Benutzer sandbox) |
| `etc/systemd/system/privatius-seal.path` | privatius: Notaus-/Ruhe-Ordner beobachten |
| `etc/systemd/system/privatius-seal.service` | privatius: Notaus-/Ruhe-Dateien root-eigen machen (Agent kann sie dann nicht loeschen) |
| `etc/systemd/system/privatius-skill.path` | privatius: Skill-Vorschläge und Freigaben von Hermes |
| `etc/systemd/system/privatius-skill.service` | privatius: Skill-Vorschläge prüfen, Besitzer per Signal fragen, freigegebene Skills übernehmen |
| `etc/systemd/system/privatius-sonntag.service` | privatius: Sonntagscheck (Selbsttest aller Hermes-Wege, Hermes-Update-Bericht) |
| `etc/systemd/system/privatius-sonntag.timer` | privatius: Sonntagscheck sonntags 09:30 (nach Rücksicherungstest 06:00, vor Wochenbericht 10:00) |
| `etc/systemd/system/privatius-spool.path` | privatius: Koeder-Anforderungen und Meldungen (web-/ext-gateway, Backup, GroupAlarm, Telefon, Pentest) |
| `etc/systemd/system/privatius-spool.service` | privatius: Koeder -> NOTAUS, Meldungen (web-/ext-gateway, Backup) -> Signal/Mail |
| `etc/systemd/system/privatius-webgw-egress.service` | privatius: Egress-Regeln fuer den Web-Container (Benutzer webgw) |
| `etc/systemd/system/privatius-woche.service` | privatius-health: Wochenbericht per Signal |
| `etc/systemd/system/privatius-woche.timer` | privatius Wochenbericht sonntags 10:00 |
| `etc/yum.repos.d/crowdsec.repo` | CrowdSec (packagecloud). Fuer EL10 gibt es (Stand 2026-12-07) kein Repo; die EL9-Pakete sind statische Go-Binaries. |
| `opt/privatius/sonntag/selbsttest_hermes.py` | privatius Sonntagscheck, Teil im Hermes-Container (uid 10000, wie Hermes selbst). |
| `usr/local/bin/git` | privatius git-schutz 1.0.0 (2026-12-14) — /usr/local/bin/git (vor /usr/bin im PATH) |
| `usr/local/bin/privatius-pod-net` | laeuft als hermes (ExecStartPost des Pods): laedt /etc/privatius/pod.nft im Pod-Netz |
| `usr/local/sbin/privatius` | privatius 1.2 (2026-12-14; 1.2: Bereich Pentest, Wartung, Images) — zentrales Menü (TUI) für alle privatius-Werkzeuge auf privatius-aicore. Als root: |
| `usr/local/sbin/privatius-alarm` | privatius-alarm 1.0.1 (2026-12-07; 1.0.1: sip brach beim ersten Mal stumm ab) — GroupAlarm + Telefon einrichten und prüfen (als root / mit sudo) |
| `usr/local/sbin/privatius-alarm-egress` | privatius-alarm-egress (2026-12-07) - Egress fuer groupalarm-gateway (galarm), Asterisk/telefon (telefon) |
| `usr/local/sbin/privatius-anruf` | privatius-anruf 1.0 (2026-12-14) — Hermes ruft den Besitzer an. Läuft als root per privatius-anruf.path. |
| `usr/local/sbin/privatius-autoupdate` | privatius-autoupdate 1.0.0 — sonntags Container-Images aktualisieren, mit Prüfung und automatischem Rückweg. |
| `usr/local/sbin/privatius-backup` | privatius-backup 2.0 (2026-12-04, Container-Stack): restic -> rest-server auf dem TrueNAS (NetBird, :30248) |
| `usr/local/sbin/privatius-cronwacht` | privatius-cronwacht 1.0.0 — Wache über Hermes' Zeitpläne (cron/jobs.json). |
| `usr/local/sbin/privatius-egress` | privatius-egress (2026-11-30) - Egress-Positivliste fuer den rootless Podman-Stack (User hermes). |
| `usr/local/sbin/privatius-extgw-ssh` | privatius-extgw-ssh 1.1.2 (2026-12-14) — Server für ext-gateway Phase 2 (SSH) verwalten. Als root. |
| `usr/local/sbin/privatius-health` | privatius-health 1.2 (2026-12-14) — Überwachung von privatius-aicore mit Meldung per Signal. |
| `usr/local/sbin/privatius-muell` | privatius-muell 1.0 (2026-12-14) — Abfuhrtermine Landkreis <REGION> (Abfallbetrieb <REGION>), Erinnerung per Signal. |
| `usr/local/sbin/privatius-pentest` | privatius-pentest 1.0 (2026-12-14) — pentest-gateway verwalten (als root). |
| `usr/local/sbin/privatius-pip` | privatius-pip 1.0.0 — Python-Pakete für Hermes' Sandbox nur mit Freigabe des Besitzers. |
| `usr/local/sbin/privatius-seal` | privatius-seal (v2, 2026-11-30) - laeuft als root per privatius-seal.path. |
| `usr/local/sbin/privatius-skill` | privatius-skill 1.0.0 — Skill-Vorschläge von Hermes, Übernahme nur mit Code des Besitzers. |
| `usr/local/sbin/privatius-sonntag` | privatius-sonntag 1.0 (2026-12-14) — Sonntagscheck: Selbsttest aller Hermes-Wege + Hermes-Update-Bericht. |
| `usr/local/sbin/privatius-stack` | privatius-stack 1.1 (2026-12-06; 1.1: auch restart/start/stop-freie englische Namen) — ganzen Container-Stack anzeigen oder neu starten. Als root bzw. mit sudo: |
| `usr/local/sbin/privatius-telefon` | privatius-telefon 1.0 (2026-12-07) — Hermes am Telefon (eingehend) einrichten. Als root / mit sudo. |
| `usr/local/share/privatius-remote/install-body.sh` | set -euo pipefail |
| `usr/local/share/privatius-remote/install-head.sh` | privatius-remote-install 2.0 (2026-12-14): richtet auf DIESEM Server den eingeschränkten Zugang für das |
| `usr/local/share/privatius-remote/privatius-remote` | privatius-remote 2.0.1 (2026-12-14; 2.0.1: status endete ohne --updates mit Fehler) — Zwangsbefehl für den Schlüssel des ext-gateway (privatius-aicore). |
| `usr/local/share/privatius-remote/privatius-remote-root` | privatius-remote-root 2.0.1 (2026-12-14; 2.0.1: Lese-Befehle enden immer mit 0) — root-Hilfsprogramm des ext-gateway-Zugangs. |

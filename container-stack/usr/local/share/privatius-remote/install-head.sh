#!/bin/bash
# privatius-remote-install 2.0 (2026-12-14): richtet auf DIESEM Server den eingeschränkten Zugang für das
# ext-gateway von privatius-aicore ein. Als root ausführen:
#     bash privatius-remote-install-<name>.sh "nginx.service docker.service" [--updates]
# Argument 1 = Dienste, die Hermes lesen/neu starten darf (leer lassen "" = nur Status).
# --updates   = Updates einspielen und Server neu starten erlauben (immer nur mit Bestätigungscode).
# Container-Status und SMART-Werte (lesen) sind immer dabei.
# Erneut ausführen ändert die Einstellungen. Entfernen:  bash privatius-remote-install-<name>.sh --entfernen

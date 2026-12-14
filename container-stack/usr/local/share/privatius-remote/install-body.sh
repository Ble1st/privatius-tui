set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Bitte als root ausführen"; exit 1; }
U=privatius-remote
if [ "${1:-}" = "--entfernen" ]; then
  userdel -r "$U" 2>/dev/null || true
  rm -f /etc/sudoers.d/privatius-remote /usr/local/sbin/privatius-remote /usr/local/sbin/privatius-remote-root \
        /etc/privatius-remote.conf /var/log/privatius-remote-update.log
  rm -rf /var/lib/privatius-remote
  echo "privatius-remote entfernt."; exit 0
fi
DIENSTE="${1:-}"
UPDATES=0
[ "${2:-}" = "--updates" ] && UPDATES=1
[ "$DIENSTE" = "--updates" ] && { echo "Dienste zuerst angeben (leer: \"\"), dann --updates"; exit 1; }
for d in $DIENSTE; do
  [[ $d =~ ^[A-Za-z0-9@_.:-]{1,80}\.(service|timer|socket|target)$ ]] || { echo "Ungültiger Dienst: $d (z. B. nginx.service)"; exit 1; }
  systemctl cat "$d" >/dev/null 2>&1 || echo "Hinweis: $d ist hier (noch) nicht bekannt."
done
SYSTEMCTL=$(command -v systemctl)
R=/usr/local/sbin/privatius-remote-root
id "$U" >/dev/null 2>&1 || useradd -r -m -d /home/$U -s /bin/bash -c "privatius ext-gateway (eingeschraenkt)" "$U"
usermod -p '*' "$U"                                   # kein Passwort, aber nicht gesperrt (Schlüssel geht)
getent group systemd-journal >/dev/null && usermod -aG systemd-journal "$U"
install -m 755 -o root -g root /dev/stdin /usr/local/sbin/privatius-remote <<'REMOTE'
@@REMOTE@@
REMOTE
install -m 755 -o root -g root /dev/stdin "$R" <<'REMOTEROOT'
@@ROOT@@
REMOTEROOT
printf '# privatius-remote: Dienste, die das ext-gateway lesen und neu starten darf\nDIENSTE="%s"\n# Updates einspielen und Server neu starten (nur mit Bestätigungscode des Besitzers): 1 = erlaubt\nUPDATES="%s"\n' \
  "$DIENSTE" "$UPDATES" > /etc/privatius-remote.conf
chmod 644 /etc/privatius-remote.conf
T=$(mktemp)
{
  echo "# privatius-remote: Neustart der freigegebenen Dienste + feste Aufrufe des Hilfsprogramms"
  for d in $DIENSTE; do echo "$U ALL=(root) NOPASSWD: $SYSTEMCTL restart $d"; done
  for a in container smart update-status; do echo "$U ALL=(root) NOPASSWD: $R $a"; done
  if [ "$UPDATES" = 1 ]; then
    echo "$U ALL=(root) NOPASSWD: $R update-start sicherheit"
    echo "$U ALL=(root) NOPASSWD: $R update-start alle"
    echo "$U ALL=(root) NOPASSWD: $R reboot"
  fi
  echo 'Defaults:privatius-remote !requiretty'
} > "$T"
visudo -cqf "$T" && install -m 440 -o root -g root "$T" /etc/sudoers.d/privatius-remote; rm -f "$T"
H=$(getent passwd "$U" | cut -d: -f6)
install -d -m 700 -o "$U" -g "$U" "$H/.ssh"
echo 'from="@@FROM@@",restrict,command="/usr/local/sbin/privatius-remote" @@PUB@@' > "$H/.ssh/authorized_keys"
chown root:"$U" "$H/.ssh/authorized_keys"; chmod 640 "$H/.ssh/authorized_keys"
command -v restorecon >/dev/null && restorecon -R "$H/.ssh" /usr/local/sbin/privatius-remote "$R" 2>/dev/null || true
echo "== Eingerichtet für Benutzer $U, Dienste: ${DIENSTE:-(keine, nur Status)}, Updates/Neustart: $([ $UPDATES = 1 ] && echo erlaubt || echo nein)"
command -v smartctl >/dev/null || echo "Hinweis: smartctl fehlt — für SMART-Werte Paket smartmontools installieren (bei virtuellen Servern unnötig)."
if command -v apt-get >/dev/null && [ "$UPDATES" = 1 ] && ! command -v unattended-upgrade >/dev/null; then
  echo "Hinweis: Für 'nur Sicherheitsupdates' Paket unattended-upgrades installieren (sonst geht nur 'alle')."
fi
if sshd -T 2>/dev/null | grep -qiE '^(allowusers|allowgroups) '; then
  echo "ACHTUNG: sshd hat AllowUsers/AllowGroups — $U dort ergänzen:"; sshd -T | grep -iE '^(allowusers|allowgroups) '
fi
sshd -T 2>/dev/null | grep -qi '^pubkeyauthentication no' && echo "ACHTUNG: PubkeyAuthentication ist aus."
echo "== Host-Key dieses Servers (zum Vergleich mit dem Pin auf privatius-aicore):"
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub

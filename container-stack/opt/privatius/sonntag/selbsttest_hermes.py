"""privatius Sonntagscheck, Teil im Hermes-Container (uid 10000, wie Hermes selbst).

Ruft die Plugin-Funktionen NUR LESEND auf (kein Schreiben, kein Senden, kein Anruf) und gibt je Prüfung eine Zeile
JSON {"name", "ok", "info"} aus. Inhalte (Mails, Termine) werden nicht ausgegeben, nur ob es geklappt hat.
"""
import base64
import importlib.util
import json
import os
import socket
import tempfile
import sqlite3
import time
import urllib.request

P = "/opt/data/plugins"
ERG = []


def plugin(name):
    sp = importlib.util.spec_from_file_location(name.replace("-", "_"), f"{P}/{name}/__init__.py")
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def pruef(name, fn):
    t = time.time()
    try:
        ok, info = fn()
    except Exception as e:  # noqa: BLE001 - jede Ausnahme ist ein Befund
        ok, info = False, f"{type(e).__name__}: {str(e)[:120]}"
    ERG.append({"name": name, "ok": bool(ok), "info": str(info)[:160], "s": round(time.time() - t, 1)})


def j(r):
    d = json.loads(r) if isinstance(r, str) else r
    if isinstance(d, dict) and (d.get("ok") is False or d.get("error")):
        return False, d.get("error") or d.get("text") or "Fehler"
    return True, "ok"


cal = plugin("privatius-calendar")
pruef("Kalender", lambda: j(cal.calendar_list({})))
pruef("Aufgaben", lambda: j(cal.todo_list({})))
pruef("Einkaufsliste", lambda: j(cal.todo_list({"liste": "einkauf"})))
web = plugin("privatius-web")
pruef("Wetter", lambda: j(web.weather({"days": 1})))
pruef("Warnungen (NINA)", lambda: j(web.warnungen({})))
mail = plugin("privatius-mail")
pruef("Mail lesen", lambda: j(mail.mail_lesen({"anzahl": 1})))
ext = plugin("privatius-ext")
pruef("Server (SSH-Ziele)", lambda: j(ext.server_status({})))
pruef("TrueNAS", lambda: j(ext.truenas_status({})))
pen = plugin("privatius-pentest")
pruef("Pentest-Gateway", lambda: j(pen.pentest_ziele({})))
docs = plugin("privatius-docs")
pruef("Dokumentenarchiv", lambda: j(docs.dokumente_suchen({"suche": "rechnung"})))


def sprache():
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(60)
    s.connect("/run/tts/tts.sock")
    s.sendall((json.dumps({"text": "Dies ist der Selbsttest am Sonntag.", "speed": 1.0}) + "\n").encode())
    d = json.loads(s.makefile().readline())
    if not d.get("ok"):
        return False, "Sprachausgabe (Piper): " + str(d.get("error"))
    fd, f = tempfile.mkstemp(prefix="selbsttest-", suffix=".wav")
    os.write(fd, base64.b64decode(d["wav_b64"]))
    os.close(fd)
    try:
        sp = plugin("privatius-sprache")
        cls = [v for v in vars(sp).values() if isinstance(v, type) and hasattr(v, "transcribe")
               and v.__module__ == sp.__name__][0]
        r = cls().transcribe(f)
    finally:
        os.unlink(f)
    t = (r.get("transcript") or "").lower()
    if not r.get("success"):
        return False, "Spracherkennung: " + str(r.get("error"))
    return ("selbsttest" in t.replace(" ", "") or "sonntag" in t), f"Piper → Voxtral: „{t[:60]}“"


pruef("Sprache (Piper + Voxtral)", sprache)


def gedaechtnis():
    c = sqlite3.connect("file:/opt/data/memory/brain.db?mode=ro", uri=True)
    rep = json.loads(c.execute("select v from meta where k='last_sleep_report'").fetchone()[0])
    alt_h = (time.time() - time.mktime(time.strptime(rep["zeit"], "%Y-%m-%d %H:%M"))) / 3600
    n = c.execute("select count(*) from memories where status='active'").fetchone()[0]
    if rep.get("fehler"):
        return False, "Nachtlauf mit Fehlern: " + "; ".join(map(str, rep["fehler"]))[:120]
    if alt_h > 30:
        return False, f"letzter Nachtlauf vor {alt_h:.0f} h"
    return True, f"Nachtlauf ok, {n} Erinnerungen"


pruef("Gedächtnis (Nachtlauf)", gedaechtnis)


def api():
    with urllib.request.build_opener(urllib.request.ProxyHandler({})).open("http://127.0.0.1:8642/health", timeout=10) as r:
        return r.status == 200, f"HTTP {r.status}"


pruef("Hermes-API (Telefon)", api)
pruef("Anruf-Ordner", lambda: (os.access("/run/anruf", os.W_OK), "beschreibbar" if os.access("/run/anruf", os.W_OK) else "nicht beschreibbar"))

for e in ERG:
    print(json.dumps(e, ensure_ascii=False))

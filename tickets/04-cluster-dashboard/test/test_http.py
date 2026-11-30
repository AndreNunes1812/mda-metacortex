#!/usr/bin/env python3
"""Sobe o servidor, confere GET e 405, derruba."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PORT = "8766"
env = os.environ.copy()
env["DASHBOARD_PORT"] = PORT
proc = subprocess.Popen(
    [sys.executable, str(ROOT / "src/server.py")],
    env=env,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
)
url = f"http://127.0.0.1:{PORT}"
fails = 0
try:
    for _ in range(40):
        try:
            urllib.request.urlopen(url + "/api/snapshot", timeout=1)
            break
        except Exception:
            time.sleep(0.15)
    else:
        print("FAIL servidor não subiu")
        sys.exit(1)

    home = urllib.request.urlopen(url + "/", timeout=3)
    html = home.read().decode()
    print("ok  GET /" if "somente leitura" in html else "FAIL GET /")
    fails += 0 if "somente leitura" in html else 1

    snap = json.load(urllib.request.urlopen(url + "/api/snapshot", timeout=30))
    print("ok  GET snapshot" if snap.get("somente_leitura") else "FAIL snapshot")
    fails += 0 if snap.get("somente_leitura") else 1

    req = urllib.request.Request(url + "/api/snapshot", data=b"{}", method="POST")
    try:
        urllib.request.urlopen(req, timeout=3)
        print("FAIL POST deveria 405")
        fails += 1
    except urllib.error.HTTPError as e:
        ok = e.code == 405
        print(("ok  " if ok else "FAIL ") + f"POST {e.code}")
        fails += 0 if ok else 1
finally:
    proc.terminate()
    try:
        proc.wait(timeout=3)
    except subprocess.TimeoutExpired:
        proc.kill()

sys.exit(0 if fails == 0 else 1)

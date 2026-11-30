#!/usr/bin/env python3
from __future__ import annotations

import json
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
sys.path.insert(0, str(SRC))
from snapshot import build  # noqa: E402


def check(name: str, cond: bool) -> int:
    print(("ok  " if cond else "FAIL ") + name)
    return 0 if cond else 1


fails = 0
snap = build()
wls = {w["id"]: w for w in snap["workloads"]}
fails += check("kube-news verificar ok", wls["kube-news"]["compliance"]["ready"])
fails += check("kube-news triagem limpa", wls["kube-news"]["triage"]["clean"])
fails += check("seletor tem achado", not wls["kube-news-seletor"]["triage"]["clean"])
fails += check("oom 24Mi", any("24Mi" in (f.get("Evidência") or "") for f in wls["fake-shop"]["triage"]["findings"]))
fails += check("tag loom", any("2.4.0" in json.dumps(f, ensure_ascii=False) for f in wls["encontros-tech"]["triage"]["findings"]))

guard = subprocess.run(
    ["bash", str(ROOT / "scripts/assert-readonly.sh"), str(ROOT / "src"), str(ROOT / "scripts")],
    check=False,
)
fails += check("assert-readonly no dashboard", guard.returncode == 0)

tmp = ROOT / "test" / "_apply_trap.sh"
tmp.write_text("kubectl apply -f x.yaml\n")
trap = subprocess.run(["bash", str(ROOT / "scripts/assert-readonly.sh"), str(tmp)], check=False)
tmp.unlink(missing_ok=True)
fails += check("assert-readonly pega kubectl apply", trap.returncode == 1)

sys.exit(0 if fails == 0 else 1)

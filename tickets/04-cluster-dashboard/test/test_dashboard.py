#!/usr/bin/env python3
from __future__ import annotations

import subprocess
import sys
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
fails += check("somente leitura", snap.get("somente_leitura") is True)
fails += check("fonte kubeconfig", snap.get("fonte") == "kubeconfig")
fails += check("tem context", isinstance(snap.get("context"), dict))
fails += check("tem pods", isinstance(snap.get("pods"), list))
fails += check("tem deployments", isinstance(snap.get("deployments"), list))
fails += check("tem services", isinstance(snap.get("services"), list))
fails += check("tem events", isinstance(snap.get("events"), list))
fails += check("não lista YAML fixo", "workloads" not in snap)

ctx = snap.get("context") or {}
if ctx.get("context") and not ctx.get("erro"):
    fails += check("leu current-context", bool(ctx.get("context")))
    fails += check("há deployment de cliente", any(d.get("namespace") in {"nyx-prod", "orion-stg", "helio-dev"} for d in snap["deployments"]))
    fails += check("há pod de cliente", any(p.get("namespace") in {"nyx-prod", "orion-stg", "helio-dev"} for p in snap["pods"]))
    fails += check("há service de cliente", any(s.get("namespace") in {"nyx-prod", "orion-stg", "helio-dev"} for s in snap["services"]))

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

src = (ROOT / "src" / "snapshot.py").read_text()
fails += check("snapshot não pina YAML T01/T02", "01-seletor.yaml" not in src and "WORKLOADS" not in src)

sys.exit(0 if fails == 0 else 1)

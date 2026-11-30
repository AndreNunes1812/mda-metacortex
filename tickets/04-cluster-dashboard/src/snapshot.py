"""Monta o snapshot do parque invocando as skills T01 e T02. Sem escrita no cluster."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
VERIFICAR = REPO / ".cursor/skills/metacortex-manifests/scripts/verificar.rb"
TRIAR = REPO / ".cursor/skills/metacortex-triagem/scripts/triar.rb"
LOOM = REPO / "tickets/02-skill-triagem/incidentes/loom-tags.txt"

WORKLOADS = [
    {
        "id": "kube-news",
        "cliente": "nyx",
        "ambiente": "prod",
        "kind": "saudavel",
        "manifest": REPO / "tickets/01-skill-manifests/manifests/nyx-prod/kube-news.yaml",
    },
    {
        "id": "kube-news-seletor",
        "cliente": "nyx",
        "ambiente": "prod",
        "kind": "incidente",
        "manifest": REPO / "tickets/02-skill-triagem/incidentes/01-seletor.yaml",
    },
    {
        "id": "fake-shop",
        "cliente": "orion",
        "ambiente": "stg",
        "kind": "incidente",
        "manifest": REPO / "tickets/02-skill-triagem/incidentes/02-oom-24mi.yaml",
    },
    {
        "id": "encontros-tech",
        "cliente": "helio",
        "ambiente": "dev",
        "kind": "incidente",
        "manifest": REPO / "tickets/02-skill-triagem/incidentes/03-imagem-ausente.yaml",
    },
]


def _run(cmd: list[str]) -> tuple[int, str]:
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    out = (proc.stdout or "") + (proc.stderr or "")
    return proc.returncode, out


def _parse_verdicts(text: str) -> list[dict]:
    findings = []
    current: dict | None = None
    for line in text.splitlines():
        if line.startswith("## Achado "):
            if current:
                findings.append(current)
            current = {"title": line}
        elif current is not None and line.startswith(
            ("Sintoma:", "Evidência:", "Causa:", "Próximo:", "Não é com você:")
        ):
            key, _, val = line.partition(":")
            current[key] = val.strip()
    if current:
        findings.append(current)
    return findings


def build() -> dict:
    items = []
    for wl in WORKLOADS:
        vcode, vout = _run(["ruby", str(VERIFICAR), str(wl["manifest"])])
        tcode, tout = _run(["ruby", str(TRIAR), str(wl["manifest"]), str(LOOM)])
        items.append(
            {
                "id": wl["id"],
                "cliente": wl["cliente"],
                "ambiente": wl["ambiente"],
                "kind": wl["kind"],
                "manifest": str(wl["manifest"].relative_to(REPO)),
                "compliance": {
                    "ready": vcode == 0,
                    "output": vout.strip(),
                },
                "triage": {
                    "clean": tcode == 0,
                    "findings": _parse_verdicts(tout),
                    "output": tout.strip(),
                },
            }
        )
    return {"parque": "metacortex", "somente_leitura": True, "workloads": items}


if __name__ == "__main__":
    print(json.dumps(build(), indent=2, ensure_ascii=False))

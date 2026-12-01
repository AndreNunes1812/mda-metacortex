"""Lê o kubeconfig do contexto corrente e lista objetos. Só GET na API."""

from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path


def kubeconfig_path() -> Path:
    raw = os.environ.get("KUBECONFIG")
    if raw:
        return Path(raw.split(os.pathsep)[0]).expanduser()
    return Path.home() / ".kube" / "config"


def current_context() -> dict:
    path = kubeconfig_path()
    info: dict = {
        "kubeconfig": str(path),
        "exists": path.is_file(),
        "context": None,
        "erro": None,
    }
    if not path.is_file():
        info["erro"] = "kubeconfig ausente"
        return info
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = line.strip()
        if stripped.startswith("current-context:"):
            info["context"] = stripped.split(":", 1)[1].strip().strip("\"'")
            break
    if not info["context"]:
        info["erro"] = "current-context vazio no kubeconfig"
    return info


def _kubectl_json(args: list[str]) -> dict:
    proc = subprocess.run(
        ["kubectl", *args, "-o", "json"],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        return {"kind": "Error", "message": (proc.stderr or proc.stdout or "").strip()}
    try:
        return json.loads(proc.stdout)
    except json.JSONDecodeError as exc:
        return {"kind": "Error", "message": str(exc)}


def _items(doc: dict) -> list[dict]:
    if doc.get("kind") == "Error":
        return []
    if "items" in doc:
        return list(doc["items"])
    return [doc] if doc else []


def cluster_snapshot() -> dict:
    ctx = current_context()
    if ctx["erro"]:
        return {
            "somente_leitura": True,
            "fonte": "kubeconfig",
            "context": ctx,
            "pods": [],
            "deployments": [],
            "services": [],
            "events": [],
        }
    context = ctx["context"]
    ns_flag = ["--context", context, "--all-namespaces"]

    pods = []
    for item in _items(_kubectl_json(["get", "pods", *ns_flag])):
        ns = item.get("metadata", {}).get("namespace")
        if ns in {"kube-system", "local-path-storage", "kube-public", "kube-node-lease"}:
            continue
        phase = item.get("status", {}).get("phase")
        ready = 0
        total = 0
        reasons = []
        for cs in item.get("status", {}).get("containerStatuses") or []:
            total += 1
            if cs.get("ready"):
                ready += 1
            waiting = (cs.get("state") or {}).get("waiting") or {}
            terminated = (cs.get("state") or {}).get("terminated") or {}
            if waiting.get("reason"):
                reasons.append(waiting["reason"])
            if terminated.get("reason"):
                reasons.append(terminated["reason"])
        pods.append(
            {
                "namespace": ns,
                "name": item.get("metadata", {}).get("name"),
                "phase": phase,
                "ready": f"{ready}/{total}",
                "reasons": reasons,
                "labels": item.get("metadata", {}).get("labels") or {},
            }
        )

    deployments = []
    for item in _items(_kubectl_json(["get", "deployments", *ns_flag])):
        ns = item.get("metadata", {}).get("namespace")
        if ns in {"kube-system", "local-path-storage"}:
            continue
        st = item.get("status") or {}
        spec = item.get("spec") or {}
        deployments.append(
            {
                "namespace": ns,
                "name": item.get("metadata", {}).get("name"),
                "replicas": spec.get("replicas"),
                "ready": st.get("readyReplicas") or 0,
                "unavailable": st.get("unavailableReplicas") or 0,
            }
        )

    services = []
    for item in _items(_kubectl_json(["get", "services", *ns_flag])):
        ns = item.get("metadata", {}).get("namespace")
        if ns in {"kube-system", "local-path-storage"}:
            continue
        spec = item.get("spec") or {}
        services.append(
            {
                "namespace": ns,
                "name": item.get("metadata", {}).get("name"),
                "type": spec.get("type"),
                "selector": spec.get("selector") or {},
                "ports": spec.get("ports") or [],
            }
        )

    events = []
    for item in _items(
        _kubectl_json(["get", "events", *ns_flag, "--field-selector", "type=Warning"])
    ):
        ns = item.get("metadata", {}).get("namespace")
        if ns in {"kube-system", "local-path-storage"}:
            continue
        obj = item.get("involvedObject") or {}
        events.append(
            {
                "namespace": ns,
                "type": item.get("type"),
                "reason": item.get("reason"),
                "message": item.get("message"),
                "object": f"{obj.get('kind')}/{obj.get('name')}",
                "count": item.get("count"),
                "lastTimestamp": item.get("lastTimestamp") or item.get("eventTime"),
            }
        )

    return {
        "somente_leitura": True,
        "fonte": "kubeconfig",
        "context": ctx,
        "pods": pods,
        "deployments": deployments,
        "services": services,
        "events": events,
    }

"""Snapshot do cluster corrente (kubeconfig) — sem YAML fixo, sem escrita."""

from __future__ import annotations

import json

from kube import cluster_snapshot


def build() -> dict:
    return cluster_snapshot()


if __name__ == "__main__":
    print(json.dumps(build(), indent=2, ensure_ascii=False))

#!/usr/bin/env python3
"""Triagem via mcp-server-kubernetes (ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true).

Não chama kubectl apply/delete. Grava a saída real de cada ferramenta MCP.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
import time
from pathlib import Path

DESTRUCTIVE = {
    "kubectl_delete",
    "uninstall_helm_chart",
    "cleanup",
    "kubectl_generic",
    "node_management",
    "exec_in_pod",
}

CHAMADOS = [
    {
        "id": "01-seletor",
        "namespace": "nyx-prod",
        "titulo": "kube-news 503 / seletor",
    },
    {
        "id": "02-oom",
        "namespace": "orion-stg",
        "titulo": "fake-shop OOM 24Mi",
    },
    {
        "id": "03-imagem",
        "namespace": "helio-dev",
        "titulo": "encontros-tech tag ausente",
    },
]


class McpStdio:
    def __init__(self) -> None:
        env = os.environ.copy()
        env["ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS"] = "true"
        self.proc = subprocess.Popen(
            ["npx", "-y", "mcp-server-kubernetes"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env=env,
        )
        assert self.proc.stdin and self.proc.stdout
        self._id = 0
        self._stderr: list[str] = []
        threading.Thread(target=self._drain_err, daemon=True).start()

    def _drain_err(self) -> None:
        assert self.proc.stderr
        for line in self.proc.stderr:
            self._stderr.append(line.decode("utf-8", errors="replace"))

    def close(self) -> None:
        try:
            self.proc.terminate()
            self.proc.wait(timeout=5)
        except Exception:
            self.proc.kill()

    def _write(self, obj: dict) -> None:
        # SDK 1.32: uma mensagem JSON por linha (sem Content-Length).
        raw = json.dumps(obj, ensure_ascii=False).encode() + b"\n"
        assert self.proc.stdin
        self.proc.stdin.write(raw)
        self.proc.stdin.flush()

    def _read(self) -> dict:
        assert self.proc.stdout
        line = self.proc.stdout.readline()
        if not line:
            raise RuntimeError("MCP fechou stdout\n" + "".join(self._stderr[-40:]))
        return json.loads(line.decode())

    def request(self, method: str, params: dict | None = None) -> dict:
        self._id += 1
        msg: dict = {"jsonrpc": "2.0", "id": self._id, "method": method}
        if params is not None:
            msg["params"] = params
        self._write(msg)
        while True:
            reply = self._read()
            if reply.get("id") == self._id:
                return reply
            # notificações do servidor

    def notify(self, method: str, params: dict | None = None) -> None:
        msg: dict = {"jsonrpc": "2.0", "method": method}
        if params is not None:
            msg["params"] = params
        self._write(msg)

    def call_tool(self, name: str, arguments: dict) -> dict:
        return self.request("tools/call", {"name": name, "arguments": arguments})


def tool_text(reply: dict) -> str:
    if "error" in reply:
        return json.dumps(reply["error"], ensure_ascii=False, indent=2)
    result = reply.get("result") or {}
    parts = []
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "text":
            parts.append(item.get("text") or "")
    if not parts:
        return json.dumps(reply, ensure_ascii=False, indent=2)
    return "\n".join(parts)


def save(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def pod_names(get_pods_text: str) -> list[str]:
    names = []
    try:
        data = json.loads(get_pods_text)
        for item in data.get("items") or []:
            n = item.get("name") or item.get("metadata", {}).get("name")
            if n:
                names.append(n)
        return names
    except json.JSONDecodeError:
        pass
    for line in get_pods_text.splitlines():
        if "name:" in line and "kube-news" in line or "fake-shop" in line or "encontros-tech" in line:
            names.append(line.split(":", 1)[1].strip())
    return names


def main() -> int:
    out_root = Path(__file__).resolve().parents[4] / "tickets/02-skill-triagem/chamados"
    mcp = McpStdio()
    try:
        time.sleep(1.5)
        init = mcp.request(
            "initialize",
            {
                "protocolVersion": "2024-11-05",
                "capabilities": {},
                "clientInfo": {"name": "metacortex-triagem", "version": "1.0.0"},
            },
        )
        save(out_root / "_mcp" / "initialize.json", json.dumps(init, ensure_ascii=False, indent=2))
        mcp.notify("notifications/initialized")
        tools = mcp.request("tools/list")
        save(out_root / "_mcp" / "tools-list.json", json.dumps(tools, ensure_ascii=False, indent=2))
        names = [t["name"] for t in (tools.get("result") or {}).get("tools") or []]
        leaked = sorted(DESTRUCTIVE & set(names))
        save(
            out_root / "_mcp" / "modo.txt",
            "ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true\n"
            f"ferramentas={', '.join(names)}\n"
            f"destrutivas_presentes={leaked or 'nenhuma'}\n",
        )
        if leaked:
            print("MCP ainda expõe ferramentas destrutivas:", leaked, file=sys.stderr)
            return 1

        ping = mcp.call_tool("ping", {})
        save(out_root / "_mcp" / "ping.txt", tool_text(ping))
        ctx = mcp.call_tool("kubectl_context", {"operation": "get"})
        save(out_root / "_mcp" / "context.txt", tool_text(ctx))

        for ch in CHAMADOS:
            ns = ch["namespace"]
            dest = out_root / ch["id"]
            log = []
            calls = [
                ("01-deployments.json", "kubectl_get", {"resourceType": "deployments", "namespace": ns, "output": "yaml"}),
                ("02-pods.json", "kubectl_get", {"resourceType": "pods", "namespace": ns, "output": "json"}),
                ("03-services.yaml", "kubectl_get", {"resourceType": "services", "namespace": ns, "output": "yaml"}),
                ("04-endpoints.yaml", "kubectl_get", {"resourceType": "endpoints", "namespace": ns, "output": "yaml"}),
                (
                    "05-events.json",
                    "kubectl_get",
                    {
                        "resourceType": "events",
                        "namespace": ns,
                        "fieldSelector": "type=Warning",
                        "output": "json",
                    },
                ),
            ]
            pods_text = ""
            for fname, tool, args in calls:
                reply = mcp.call_tool(tool, args)
                text = tool_text(reply)
                save(dest / fname, text)
                log.append(f"{tool} {args} -> {fname} ({len(text)} bytes)")
                if fname.startswith("02-pods"):
                    pods_text = text
            for i, name in enumerate(pod_names(pods_text), start=1):
                reply = mcp.call_tool(
                    "kubectl_describe",
                    {"resourceType": "pods", "name": name, "namespace": ns},
                )
                text = tool_text(reply)
                save(dest / f"06-describe-{name}.txt", text)
                log.append(f"kubectl_describe pods/{name}")
            save(dest / "mcp-chamadas.txt", "\n".join(log) + "\n")
            print(f"ok  {ch['id']} ns={ns}")
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())

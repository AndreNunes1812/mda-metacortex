#!/usr/bin/env python3
"""Dashboard somente leitura do cluster Metacortex. Sem mutação no cluster."""

from __future__ import annotations

import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from snapshot import build  # noqa: E402

ROOT = Path(__file__).resolve().parent
INDEX = ROOT / "static" / "index.html"
PORT = int(__import__("os").environ.get("DASHBOARD_PORT", "8765"))


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def do_GET(self) -> None:
        if self.path.split("?", 1)[0] == "/api/snapshot":
            body = json.dumps(build(), ensure_ascii=False).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)
            return
        if self.path.split("?", 1)[0] in ("/", "/index.html"):
            body = INDEX.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        self.send_error(404, "não encontrado")

    def do_POST(self) -> None:
        self._somente_leitura()

    def do_PUT(self) -> None:
        self._somente_leitura()

    def do_PATCH(self) -> None:
        self._somente_leitura()

    def do_DELETE(self) -> None:
        self._somente_leitura()

    def _somente_leitura(self) -> None:
        body = b'{"erro":"somente leitura"}'
        self.send_response(405)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Allow", "GET")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def main() -> None:
    httpd = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"dashboard leitura http://127.0.0.1:{PORT}", flush=True)
    httpd.serve_forever()


if __name__ == "__main__":
    main()

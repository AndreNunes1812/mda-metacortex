#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def log_message(self, *_args):
        return

    def _ok(self, body=b"ok"):
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.startswith("/ready"):
            self._ok(b"ready")
        elif self.path.startswith("/health"):
            self._ok(b"health")
        elif self.path.startswith("/metrics"):
            self._ok(b"# TYPE up gauge\nup 1\n")
        else:
            self._ok(b"kube-news stub")


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), H).serve_forever()

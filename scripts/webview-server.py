#!/usr/bin/env python3
"""Loopback-only HTTP server bridging Vuplex Chromium CDP targets to webview-viewer.html."""

from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import urllib.request

VIEWER_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "webview-viewer.html")
DEBUG_PORT = int(os.environ.get("BD2_DEBUG_PORT", "9222"))
VIEWER_PORT = int(os.environ.get("BD2_VIEWER_PORT", "9223"))


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/" or self.path.startswith("/?"):
            with open(VIEWER_PATH, "rb") as f:
                data = f.read()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)
        elif self.path == "/targets":
            try:
                with urllib.request.urlopen(f"http://127.0.0.1:{DEBUG_PORT}/json/list", timeout=2) as r:
                    body = r.read()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.send_header("Cache-Control", "no-store")
                self.end_headers()
                self.wfile.write(body)
            except Exception:
                self.send_response(502)
                self.send_header("Content-Type", "application/json")
                self.end_headers()
                self.wfile.write(b"[]")
        else:
            self.send_error(404)

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    ReusableThreadingHTTPServer(("127.0.0.1", VIEWER_PORT), Handler).serve_forever()

"""Server statis build/web dengan header persis seperti vercel.json.

Dipakai untuk menguji CSP sebelum deploy:
    python audit/serve_csp.py 8131
"""
import functools
import http.server
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build", "web")
AKAR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
cfg = json.load(open(os.path.join(AKAR, "vercel.json"), encoding="utf-8"))
HEADER = {}
for blok in cfg["headers"]:
    if blok["source"] == "/(.*)":
        HEADER = {h["key"]: h["value"] for h in blok["headers"]}


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for k, v in HEADER.items():
            self.send_header(k, v)
        super().end_headers()

    def log_message(self, *a):
        pass


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8131
handler = functools.partial(Handler, directory=ROOT)
print("menyajikan %s di :%d dengan %d header" % (ROOT, port, len(HEADER)))
http.server.ThreadingHTTPServer(("127.0.0.1", port), handler).serve_forever()

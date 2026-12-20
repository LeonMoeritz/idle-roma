"""Takes the files the web version sends while exporting. Run: python receive.py <folder of the Godot project>"""
import pathlib, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
ROOT = pathlib.Path(sys.argv[1]).resolve()
OK = ("tools/raw/", "data/", "icons/")
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"])); rel = self.path.lstrip("/"); p = (ROOT / rel).resolve()
        good = self.headers.get("Origin") == "http://127.0.0.1:8377" and rel.startswith(OK) and ROOT in p.parents and ".." not in rel
        if good: p.parent.mkdir(parents=True, exist_ok=True); p.write_bytes(body)
        self.send_response(200 if good else 403); self.send_header("Access-Control-Allow-Origin", "http://127.0.0.1:8377"); self.end_headers()
    def log_message(self, *a): pass
HTTPServer(("127.0.0.1", 8378), H).serve_forever()

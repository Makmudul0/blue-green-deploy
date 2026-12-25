import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer


VERSION = os.environ.get("APP_VERSION", "v1")
COLOR = os.environ.get("APP_COLOR", "blue")
PORT = int(os.environ.get("PORT", "8081"))


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            # HEALTH_FAIL=1 lets me test that a bad release never goes live.
            if os.environ.get("HEALTH_FAIL") == "1":
                self.send_json(500, {"status": "bad", "color": COLOR, "version": VERSION})
            else:
                self.send_json(200, {"status": "ok", "color": COLOR, "version": VERSION})
        elif self.path == "/":
            self.send_json(200, {"message": "hello from the sample app", "color": COLOR, "version": VERSION})
        else:
            self.send_json(404, {"error": "not found"})

    def send_json(self, code, data):
        body = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    print(f"{COLOR} {VERSION} listening on {PORT}", flush=True)
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()

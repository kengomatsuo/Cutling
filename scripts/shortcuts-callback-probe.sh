#!/bin/bash
# A device-queue job: serves http://127.0.0.1:8765 and prints every request, while ShortcutsCallbackProbeUITests runs a
# missing shortcut through Shortcuts' x-callback-url with its callbacks pointed here.
repo="$(cd "$(dirname "$0")/.." && pwd)"
python3 -u -c '
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        print("CALLBACK", self.path, flush=True); self.send_response(200); self.end_headers(); self.wfile.write(b"ok")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", 8765), H).serve_forever()' &
server=$!
# What Shortcuts opens back, from the system log, whatever app the callback names.
xcrun simctl spawn "$DEVICE_QUEUE_UDID" log stream --style compact --predicate 'eventMessage CONTAINS "8765" OR eventMessage CONTAINS "shortcut-error" OR eventMessage CONTAINS "errorMessage"' | sed -u "s/^/LOG /" | head -c 20000 &
logger=$!
"$repo/scripts/ui-test.sh" ShortcutsCallbackProbeUITests
kill $server $logger

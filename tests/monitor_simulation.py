"""Isolated monitor-failure drill. It serves only synthetic HTTP 503 responses."""

from __future__ import annotations

import csv
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class FailureHandler(BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        self.send_response(503)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"status":"error","database":"error"}')

    def log_message(self, format: str, *args: object) -> None:
        return


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    monitor = root / "scripts" / "monitor.py"
    with tempfile.TemporaryDirectory(prefix="cesarcontrol-monitor-drill-") as temp_dir:
        output = Path(temp_dir) / "simulacro-monitor.csv"
        server = ThreadingHTTPServer(("127.0.0.1", 0), FailureHandler)
        worker = threading.Thread(target=server.serve_forever, daemon=True)
        worker.start()
        try:
            result = subprocess.run(
                [
                    sys.executable,
                    str(monitor),
                    "--url",
                    f"http://127.0.0.1:{server.server_port}/api/health",
                    "--log-path",
                    str(output),
                    "--interval",
                    "0",
                    "--samples",
                    "3",
                    "--critical-after",
                    "3",
                ],
                capture_output=True,
                text=True,
                check=True,
            )
        finally:
            server.shutdown()
            worker.join(timeout=2)
            server.server_close()

        with output.open(encoding="utf-8", newline="") as stream:
            rows = list(csv.DictReader(stream))
        severities = [row["severity"] for row in rows]
        if severities != ["ERROR", "ERROR", "CRITICAL"]:
            raise SystemExit(f"Unexpected drill severities: {severities}; output={result.stdout}")
        print(f"SIMULACRO: {len(rows)} fallas aisladas -> {' > '.join(severities)}; servicio compartido intacto")
        return 0


if __name__ == "__main__":
    raise SystemExit(main())

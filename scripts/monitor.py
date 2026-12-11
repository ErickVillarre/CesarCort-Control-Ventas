#!/usr/bin/env python3
"""Independent HTTP health monitor for the local APF3 demo."""

from __future__ import annotations

import argparse
import csv
import json
import os
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


FIELDS = ["timestamp_utc", "status_code", "status", "latency_ms", "severity", "consecutive_failures", "detail"]


def default_log_path() -> Path:
    base = Path(os.environ.get("LOCALAPPDATA", Path.home() / ".local"))
    return base / "CesarControl" / "apf3-demo" / "monitor.csv"


def probe(url: str, timeout: float) -> tuple[int, str, float, str]:
    request = Request(url, headers={"User-Agent": "CesarControl-Demo-Monitor/1.0"})
    start = time.perf_counter()
    try:
        with urlopen(request, timeout=timeout) as response:
            body = response.read(4096)
            status_code = response.status
        latency = (time.perf_counter() - start) * 1000
        try:
            payload = json.loads(body.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError):
            return status_code, "error", latency, "invalid_health_payload"
        healthy = status_code == 200 and payload.get("status") == "ok" and payload.get("database") == "ok"
        return status_code, "ok" if healthy else "error", latency, "healthy" if healthy else "unhealthy_dependency"
    except HTTPError as error:
        return error.code, "error", (time.perf_counter() - start) * 1000, f"http_{error.code}"
    except (URLError, TimeoutError, OSError):
        return 0, "error", (time.perf_counter() - start) * 1000, "connection_failed"


def append_row(path: Path, row: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    needs_header = not path.exists() or path.stat().st_size == 0
    with path.open("a", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=FIELDS)
        if needs_header:
            writer.writeheader()
        writer.writerow(row)
        stream.flush()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default=os.environ.get("MONITOR_URL"), help="Health endpoint, e.g. https://demo.trycloudflare.com/api/health")
    parser.add_argument("--log-path", type=Path, default=default_log_path())
    parser.add_argument("--interval", type=float, default=60)
    parser.add_argument("--timeout", type=float, default=10)
    parser.add_argument("--warning-ms", type=float, default=1200)
    parser.add_argument("--critical-after", type=int, default=3)
    parser.add_argument("--samples", type=int, default=0, help="Stop after this many samples; 0 runs until stopped")
    args = parser.parse_args()

    if not args.url:
        parser.error("indica --url o define MONITOR_URL")
    if args.interval < 0 or args.timeout <= 0 or args.critical_after < 1 or args.samples < 0:
        parser.error("interval, timeout, critical-after o samples fuera de rango")

    failures = 0
    sample = 0
    while args.samples == 0 or sample < args.samples:
        status_code, status, latency_ms, detail = probe(args.url, args.timeout)
        if status == "ok":
            failures = 0
            severity = "WARNING" if latency_ms > args.warning_ms else "INFO"
        else:
            failures += 1
            severity = "CRITICAL" if failures >= args.critical_after else "ERROR"

        row = {
            "timestamp_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "status_code": status_code,
            "status": status,
            "latency_ms": round(latency_ms, 2),
            "severity": severity,
            "consecutive_failures": failures,
            "detail": detail,
        }
        append_row(args.log_path, row)
        print(f"{row['timestamp_utc']} {severity} status={status_code} latency_ms={row['latency_ms']} failures={failures}", flush=True)
        sample += 1
        if args.samples == 0 or sample < args.samples:
            time.sleep(args.interval)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

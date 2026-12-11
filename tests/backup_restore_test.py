"""Exercise backup and restore using a throwaway SQLite file."""

from __future__ import annotations

import json
import sqlite3
import subprocess
import sys
import tempfile
from contextlib import closing
from pathlib import Path


def run(*args: str) -> dict[str, object]:
    result = subprocess.run([sys.executable, *args], check=True, capture_output=True, text=True)
    return json.loads(result.stdout)


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    utility = str(root / "scripts" / "db_backup.py")
    with tempfile.TemporaryDirectory(prefix="cesarcontrol-backup-restore-") as temp_dir:
        temp = Path(temp_dir)
        source = temp / "source.sqlite"
        backup_dir = temp / "backups"
        restored = temp / "restored.sqlite"
        with closing(sqlite3.connect(source)) as database:
            database.execute("CREATE TABLE synthetic_rows (id INTEGER PRIMARY KEY, label TEXT NOT NULL)")
            database.executemany("INSERT INTO synthetic_rows(label) VALUES (?)", [("melamina",), ("bisagra",)])
            database.commit()

        backup = run(utility, "backup", str(source), "--output-dir", str(backup_dir))
        restore = run(utility, "restore", backup["path"], "--to", str(restored))
        assert backup["integrity"] == restore["integrity"] == "ok"
        assert backup["counts"] == restore["counts"] == {"synthetic_rows": 2}
        assert backup["sha256"] == restore["sha256"]

        try:
            run(utility, "restore", backup["path"], "--to", str(restored))
        except subprocess.CalledProcessError:
            pass
        else:
            raise AssertionError("restore overwrote an existing destination")

        print("BACKUP/RESTORE: copia y restauración a otra base verificadas; destino existente rechazado.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Create and validate SQLite backups, or restore into a new file only."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sqlite3
from contextlib import closing
from datetime import datetime, timezone
from pathlib import Path


def default_backup_dir() -> Path:
    base = Path(os.environ.get("LOCALAPPDATA", Path.home() / ".local"))
    return base / "CesarControl" / "apf3-demo" / "backups"


def database_summary(path: Path) -> dict[str, object]:
    with closing(sqlite3.connect(path)) as connection:
        check = connection.execute("PRAGMA integrity_check").fetchone()[0]
        if check != "ok":
            raise RuntimeError(f"SQLite integrity_check failed: {check}")
        tables = [
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
            )
        ]
        counts = {
            table: connection.execute(f'SELECT COUNT(*) FROM "{table.replace(chr(34), chr(34) * 2)}"').fetchone()[0]
            for table in tables
        }
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    return {"integrity": check, "table_count": len(tables), "counts": counts, "sha256": digest}


def copy_database(source: Path, destination: Path) -> None:
    if not source.is_file():
        raise FileNotFoundError(f"Database not found: {source}")
    if destination.exists():
        raise FileExistsError(f"Destination already exists; refusing to overwrite: {destination}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_name(destination.name + ".writing")
    if temporary.exists():
        raise FileExistsError(f"Temporary destination already exists: {temporary}")

    try:
        with closing(sqlite3.connect(f"file:{source.as_posix()}?mode=ro", uri=True)) as source_db:
            with closing(sqlite3.connect(temporary)) as target_db:
                source_db.backup(target_db)
        database_summary(temporary)
        os.rename(temporary, destination)
    except Exception:
        if temporary.exists():
            temporary.unlink()
        raise


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)

    backup_parser = subparsers.add_parser("backup", help="create a timestamped validated backup")
    backup_parser.add_argument("database", type=Path)
    backup_parser.add_argument("--output-dir", type=Path, default=default_backup_dir())

    restore_parser = subparsers.add_parser("restore", help="restore into a new SQLite file")
    restore_parser.add_argument("backup", type=Path)
    restore_parser.add_argument("--to", type=Path, required=True)

    args = parser.parse_args()
    if args.command == "backup":
        name = f"cesarcontrol-{datetime.now(timezone.utc):%Y%m%dT%H%M%SZ}.sqlite"
        destination = args.output_dir / name
        copy_database(args.database, destination)
        result = {"operation": "backup", "path": str(destination), **database_summary(destination)}
    else:
        copy_database(args.backup, args.to)
        result = {"operation": "restore", "path": str(args.to), **database_summary(args.to)}

    print(json.dumps(result, ensure_ascii=False, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

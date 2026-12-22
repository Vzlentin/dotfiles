#!/usr/bin/env python3
"""Print the last N user and assistant text messages of a Pi session or Herdr pane."""

import json
import os
import subprocess
import sys
from pathlib import Path

HERDR_TIMEOUT_SECONDS = 10


def sessions_root() -> Path:
    base = os.environ.get("PI_CODING_AGENT_DIR")
    root = Path(base).expanduser() if base else Path.home() / ".pi" / "agent"
    return root / "sessions"


def safe_mtime(path: Path) -> float:
    try:
        return path.stat().st_mtime
    except OSError:
        return 0.0


def is_existing_file(path: Path) -> bool:
    try:
        return path.is_file()
    except OSError:
        return False


def session_of_pane(pane_id: str) -> str:
    """Return the session path or ID that Herdr's Pi integration reported for the pane."""
    try:
        proc = subprocess.run(
            ["herdr", "pane", "get", pane_id],
            capture_output=True,
            text=True,
            timeout=HERDR_TIMEOUT_SECONDS,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise SystemExit(f"could not run herdr: {error}")
    if proc.returncode != 0:
        raise SystemExit(f"herdr pane get failed: {proc.stderr.strip() or proc.returncode}")

    session = json.loads(proc.stdout)["result"]["pane"].get("agent_session")
    if session is None or session["agent"] != "pi":
        raise SystemExit(f"no Pi session in pane {pane_id}")
    return session["value"]


def resolve_session(target: str) -> Path:
    path = Path(target).expanduser()
    if is_existing_file(path):
        return path
    if ":" in target:
        return resolve_session(session_of_pane(target))

    matches = sorted(sessions_root().glob(f"*/*{target}*.jsonl"), key=safe_mtime, reverse=True)
    if not matches:
        raise SystemExit(f"no session found for {target}")
    return matches[0]


def active_branch(rows: list[dict]) -> list[dict]:
    by_id = {row["id"]: row for row in rows if "id" in row}
    if not rows or "id" not in rows[-1]:
        return rows
    chain = []
    cur = rows[-1]
    seen = set()
    while cur and cur.get("id") not in seen:
        chain.append(cur)
        seen.add(cur.get("id"))
        pid = cur.get("parentId")
        cur = by_id.get(pid) if pid else None
    chain.reverse()
    return chain


def extract_text(content: object) -> str:
    if isinstance(content, str):
        return content.strip()
    if not isinstance(content, list):
        return ""
    parts = [
        block.get("text", "")
        for block in content
        if isinstance(block, dict)
        and block.get("type") == "text"
        and isinstance(block.get("text"), str)
        and block.get("text", "").strip()
    ]
    return "\n".join(parts).strip()


def read_rows(session_path: Path) -> list[dict]:
    rows = []
    try:
        with session_path.open(encoding="utf-8", errors="replace") as handle:
            for line in handle:
                if not line.strip():
                    continue
                try:
                    row = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if isinstance(row, dict):
                    rows.append(row)
    except OSError as error:
        raise SystemExit(f"could not read {session_path}: {error}")
    return rows


def main(argv: list[str]) -> int:
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(
            "Usage: pi-turns.py <pane-id | session-id | path.jsonl> [count=6]",
            file=sys.stderr,
        )
        return 2

    target = argv[1]
    if len(argv) > 2:
        try:
            limit = int(argv[2])
        except ValueError:
            print(f"invalid count {argv[2]!r}: expected a non-negative integer", file=sys.stderr)
            return 2
        if limit < 0:
            print(f"invalid count {limit}: expected a non-negative integer", file=sys.stderr)
            return 2
    else:
        limit = 6

    session_path = resolve_session(target)
    rows = read_rows(session_path)
    branch = active_branch(rows)
    turns = []
    for row in branch:
        msg = row.get("message")
        if not isinstance(msg, dict):
            continue
        role = msg.get("role")
        if role not in ("user", "assistant"):
            continue
        text = extract_text(msg.get("content"))
        if text:
            turns.append((role, row.get("id", ""), text))

    selected = turns[-limit:] if limit > 0 else []
    print(f"session: {session_path}")
    for role, oid, text in selected:
        print(f"=== {role.upper()} ({oid}) ===")
        print(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))

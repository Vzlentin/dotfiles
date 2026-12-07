#!/usr/bin/env python3
"""Print the last N user and assistant text messages of a Pi session or hc terminal."""

import json
import os
import subprocess
import sys
from pathlib import Path

HC_TIMEOUT_SECONDS = 10


def sessions_root() -> Path:
    base = os.environ.get("PI_CODING_AGENT_DIR")
    root = Path(base).expanduser() if base else Path.home() / ".pi" / "agent"
    return root / "sessions"


def slug_of_cwd(cwd: str) -> str:
    return "--" + cwd.strip("/").replace("/", "-") + "--"


def safe_mtime(path: Path) -> float:
    try:
        return path.stat().st_mtime
    except OSError:
        return 0.0


def safe_resolve(path: Path) -> Path | None:
    try:
        return path.resolve()
    except OSError:
        return None


def is_existing_file(path: Path) -> bool:
    try:
        return path.is_file()
    except OSError:
        return False


def current_session_path() -> Path | None:
    raw = os.environ.get("PI_SESSION_FILE", "")
    if not raw:
        return None
    return safe_resolve(Path(raw).expanduser())


def resolve_from_hc(target: str, root: Path) -> tuple[Path | None, str | None]:
    try:
        proc = subprocess.run(
            ["hc", "get", target],
            capture_output=True,
            text=True,
            timeout=HC_TIMEOUT_SECONDS,
            check=False,
        )
    except FileNotFoundError:
        return None, "hc not found on PATH"
    except subprocess.TimeoutExpired:
        raise SystemExit(f"hc get timed out after {HC_TIMEOUT_SECONDS}s for {target}")
    except OSError as error:
        return None, f"failed to run hc: {error}"

    if proc.returncode != 0:
        detail = proc.stderr.strip() or proc.stdout.strip() or f"exit {proc.returncode}"
        return None, f"hc get failed: {detail}"

    try:
        info = json.loads(proc.stdout)
    except json.JSONDecodeError as error:
        raise SystemExit(f"invalid JSON from hc get {target}: {error}")

    if not isinstance(info, dict):
        raise SystemExit(f"unexpected JSON from hc get {target}")

    foreground = info.get("foreground")
    cwd = (foreground.get("cwd") if isinstance(foreground, dict) else None) or info.get("cwd")
    if not cwd:
        raise SystemExit(f"no cwd found for terminal {target}")

    folder = root / slug_of_cwd(cwd)
    current = current_session_path()
    own_term = os.environ.get("HC_TERMINAL_ID", "")
    candidates = [
        p
        for p in folder.glob("*.jsonl")
        if target == own_term or current is None or safe_resolve(p) != current
    ]
    candidates.sort(key=safe_mtime, reverse=True)
    if not candidates:
        raise SystemExit(f"no session file in {folder}")
    return candidates[0], None


def resolve_session(target: str) -> Path:
    path = Path(target).expanduser()
    if is_existing_file(path):
        return path

    root = sessions_root()
    hc_path, hc_error = resolve_from_hc(target, root)
    if hc_path is not None:
        return hc_path

    matches = sorted(root.glob(f"*/*{target}*.jsonl"), key=safe_mtime, reverse=True)
    if matches:
        return matches[0]

    detail = f" ({hc_error})" if hc_error else ""
    raise SystemExit(f"no session or terminal found for {target}{detail}")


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
            "Usage: pi-turns.py <hc-terminal | session-id | path.jsonl> [count=6]",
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

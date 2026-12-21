#!/usr/bin/env python3
"""Resolve a multiplexer pane to its running Pi session file or tlh target.

Supports positional selectors (left, right, above, below, other), pane labels,
and full or suffix pane IDs in Rex and tmux. Omit the target to list all panes
in the active window.
"""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

POSITION_WORDS = frozenset({"left", "right", "above", "below", "up", "down", "other"})
TLH_CONV_RE = re.compile(r"\bconversation\s+#(\d+)\b|\bconv(?:ersation)?[:#\s]+(\d+)\b", re.IGNORECASE)
TLH_RUN_RE = re.compile(r"\brun\s+#(\d+)\b", re.IGNORECASE)


def state_dir():
    xdg = os.environ.get("XDG_STATE_HOME", "")
    base = Path(xdg).expanduser() if xdg else Path.home() / ".local" / "state"
    return base / "pi" / "panes"


def sessions_root():
    base = os.environ.get("PI_CODING_AGENT_DIR", "")
    root = Path(base).expanduser() if base else Path.home() / ".pi" / "agent"
    return root / "sessions"


def pid_alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def read_cmdline(pid):
    try:
        raw = Path(f"/proc/{pid}/cmdline").read_bytes()
    except OSError:
        return []
    return [part.decode("utf-8", errors="replace") for part in raw.split(b"\0") if part]


def run_cmd(argv):
    proc = subprocess.run(argv, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip() or f"{argv[0]} exited with {proc.returncode}")
    return proc.stdout


def load_pi_state(pid, pane_id):
    directory = state_dir()
    if not directory.is_dir():
        return None
    if pid is not None:
        direct = directory / f"{pid}.json"
        if direct.is_file():
            try:
                data = json.loads(direct.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                data = None
            if isinstance(data, dict) and data.get("pid") == pid and pid_alive(pid):
                return data
    if pane_id:
        matches = []
        for path in directory.glob("*.json"):
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                continue
            if not isinstance(data, dict):
                continue
            rec_pid = data.get("pid")
            if data.get("paneId") == pane_id and isinstance(rec_pid, int) and pid_alive(rec_pid):
                matches.append(data)
        if matches:
            matches.sort(key=lambda item: item.get("updatedAt", 0), reverse=True)
            return matches[0]
    return None


def encode_cwd(cwd):
    cleaned = cwd.strip("/")
    return f"--{cleaned.replace('/', '-')}--"


def recent_sessions_for_cwd(cwd, limit=3):
    if not cwd:
        return []
    folder = sessions_root() / encode_cwd(cwd)
    if not folder.is_dir():
        return []
    files = sorted(folder.glob("*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True)
    return [str(path) for path in files[:limit]]


def parse_tlh_cmdline(cmdline):
    result = {}
    for idx, token in enumerate(cmdline):
        if token in ("--conversation", "--conversation-id") and idx + 1 < len(cmdline):
            if cmdline[idx + 1].isdigit():
                result["conversationId"] = int(cmdline[idx + 1])
        elif token.startswith("--conversation="):
            val = token.split("=", 1)[1]
            if val.isdigit():
                result["conversationId"] = int(val)
        elif token == "runs" and idx + 1 < len(cmdline) and cmdline[idx + 1].isdigit():
            result["taskId"] = int(cmdline[idx + 1])
    return result


def parse_tlh_screen(text):
    result = {}
    conv_match = TLH_CONV_RE.search(text)
    if conv_match:
        num = conv_match.group(1) or conv_match.group(2)
        if num and num.isdigit():
            result["conversationId"] = int(num)
    run_match = TLH_RUN_RE.search(text)
    if run_match and run_match.group(1).isdigit():
        result["taskId"] = int(run_match.group(1))
    return result


def collect_rex_rects(node, out):
    if not isinstance(node, dict):
        return
    block_id = node.get("block_id")
    rect = node.get("rect")
    if isinstance(block_id, str) and isinstance(rect, list) and len(rect) == 4:
        out[block_id] = tuple(float(v) for v in rect)
    split = node.get("split")
    if isinstance(split, dict):
        collect_rex_rects(split.get("before"), out)
        collect_rex_rects(split.get("after"), out)


def rex_panes():
    raw = run_cmd(["rex", "session", "inspect", "--json"])
    session = json.loads(raw)
    active_window_id = session.get("active_window_id")
    current_block = os.environ.get("REX_BLOCK", "")
    panes = []
    for window in session.get("windows", []):
        is_active = window.get("window_id") == active_window_id
        for layer in window.get("layers", []):
            rects = {}
            collect_rex_rects(layer.get("layout"), rects)
            for block in layer.get("blocks", []):
                bid = block.get("block_id", "")
                rect = rects.get(bid, (0.0, 0.0, 0.0, 0.0))
                panes.append(
                    {
                        "multiplexer": "rex",
                        "paneId": bid,
                        "label": block.get("label", ""),
                        "windowId": window.get("window_id", ""),
                        "activeWindow": is_active,
                        "current": bid == current_block,
                        "rect": rect,
                    }
                )
    return panes


def rex_enrich(pane):
    bid = pane["paneId"]
    try:
        proc = json.loads(run_cmd(["rex", "block", "call", "-b", bid, "process"]))
    except (RuntimeError, json.JSONDecodeError):
        proc = {}
    fg = proc.get("foreground") or proc.get("child") or {}
    pid = fg.get("pid")
    argv0 = fg.get("argv0") or fg.get("name") or ""
    cwd = fg.get("cwd") or ""
    cmdline = read_cmdline(pid) if isinstance(pid, int) else []
    pane["pid"] = pid
    pane["program"] = argv0
    pane["cwd"] = cwd
    pane["cmdline"] = cmdline
    resolve_program_target(pane, capture_fn=rex_capture)
    return pane


def rex_capture(pane_id):
    try:
        return run_cmd(["rex", "capture", "-b", pane_id, "--trim"])
    except RuntimeError:
        return ""


def tmux_panes():
    fmt = "#{pane_id}\t#{pane_pid}\t#{pane_current_command}\t#{pane_current_path}\t#{pane_left}\t#{pane_top}\t#{pane_width}\t#{pane_height}\t#{window_active}\t#{pane_title}"
    raw = run_cmd(["tmux", "list-panes", "-a", "-F", fmt])
    current_pane = os.environ.get("TMUX_PANE", "")
    panes = []
    for line in raw.splitlines():
        parts = line.split("\t")
        if len(parts) < 10:
            continue
        pid = int(parts[1]) if parts[1].isdigit() else None
        rect = (float(parts[4]), float(parts[5]), float(parts[6]), float(parts[7]))
        panes.append(
            {
                "multiplexer": "tmux",
                "paneId": parts[0],
                "label": parts[9],
                "activeWindow": parts[8] == "1",
                "current": parts[0] == current_pane,
                "rect": rect,
                "pid": pid,
                "program": parts[2],
                "cwd": parts[3],
                "cmdline": read_cmdline(pid) if pid is not None else [],
            }
        )
    return panes


def tmux_capture(pane_id):
    try:
        return run_cmd(["tmux", "capture-pane", "-p", "-t", pane_id])
    except RuntimeError:
        return ""


def tmux_enrich(pane):
    resolve_program_target(pane, capture_fn=tmux_capture)
    return pane


def is_pi_process(program, cmdline):
    if program == "pi" or program.endswith("/pi"):
        return True
    return any(tok == "pi" or tok.endswith("/pi") or "pi-coding-agent" in tok for tok in cmdline[:3])


def is_tlh_process(program, cmdline):
    if program == "tlh" or program.endswith("/tlh"):
        return True
    return any(tok == "tlh" or tok.endswith("/tlh") or "/packages/tlh/" in tok for tok in cmdline[:3])


def resolve_program_target(pane, capture_fn):
    pid = pane.get("pid")
    pane_id = pane.get("paneId", "")
    program = pane.get("program", "")
    cmdline = pane.get("cmdline", [])

    state = load_pi_state(pid, pane_id)
    if state is not None:
        pane["kind"] = "pi"
        pane["sessionFile"] = state.get("sessionFile")
        pane["sessionId"] = state.get("sessionId")
        pane["source"] = "state"
        return

    if is_pi_process(program, cmdline):
        pane["kind"] = "pi"
        pane["sessionFile"] = None
        pane["candidates"] = recent_sessions_for_cwd(pane.get("cwd", ""))
        pane["source"] = "cwd-recent-fallback"
        return

    if is_tlh_process(program, cmdline):
        pane["kind"] = "tlh"
        target = parse_tlh_cmdline(cmdline)
        screen = capture_fn(pane_id)
        if screen:
            for key, value in parse_tlh_screen(screen).items():
                target.setdefault(key, value)
        pane.update(target)
        pane["source"] = "cmdline+screen"
        return

    pane["kind"] = "other"


def select_by_position(panes, direction):
    active = [p for p in panes if p.get("activeWindow")]
    pool = active if active else panes
    current = next((p for p in pool if p.get("current")), None)
    others = [p for p in pool if not p.get("current")]
    if direction == "other":
        return others if len(others) == 1 else others
    if current is None:
        if direction == "left":
            return [min(pool, key=lambda p: p["rect"][0])] if pool else []
        if direction == "right":
            return [max(pool, key=lambda p: p["rect"][0])] if pool else []
        return pool

    cx = current["rect"][0] + current["rect"][2] / 2.0
    cy = current["rect"][1] + current["rect"][3] / 2.0
    candidates = []
    for p in others:
        px = p["rect"][0] + p["rect"][2] / 2.0
        py = p["rect"][1] + p["rect"][3] / 2.0
        if direction == "left" and px < cx - 1e-6:
            candidates.append((cx - px + abs(cy - py), p))
        elif direction == "right" and px > cx + 1e-6:
            candidates.append((px - cx + abs(cy - py), p))
        elif direction in ("above", "up") and py < cy - 1e-6:
            candidates.append((cy - py + abs(cx - px), p))
        elif direction in ("below", "down") and py > cy + 1e-6:
            candidates.append((py - cy + abs(cx - px), p))
    candidates.sort(key=lambda pair: pair[0])
    return [candidates[0][1]] if candidates else []


def select_panes(panes, target):
    if not target:
        active = [p for p in panes if p.get("activeWindow")]
        return active if active else panes
    low = target.lower()
    if low in POSITION_WORDS:
        return select_by_position(panes, low)
    exact_id = [p for p in panes if p["paneId"] == target or p["paneId"].endswith(target)]
    if exact_id:
        return exact_id
    exact_label = [p for p in panes if p.get("label", "").lower() == low]
    if exact_label:
        return exact_label
    partial_label = [p for p in panes if low in p.get("label", "").lower()]
    return partial_label


def parse_args(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "target",
        nargs="?",
        help="left, right, above, below, other, a pane label, or a pane ID (omit to list active window)",
    )
    return parser.parse_args(argv)


def main(argv):
    args = parse_args(argv)
    if os.environ.get("TMUX"):
        panes = tmux_panes()
        enrich = tmux_enrich
    elif os.environ.get("REX_BLOCK"):
        panes = rex_panes()
        enrich = rex_enrich
    else:
        print(json.dumps({"error": "Not inside a supported multiplexer (TMUX or REX_BLOCK unset)"}))
        return 1

    matched = select_panes(panes, args.target)
    if not matched:
        print(json.dumps({"error": f"No pane matched {args.target!r}"}))
        return 1

    enriched = [enrich(p) for p in matched]
    output = enriched[0] if args.target and len(enriched) == 1 else enriched
    print(json.dumps(output, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

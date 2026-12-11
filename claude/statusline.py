#!/usr/bin/env python3
"""Claude Code status line: ctx % · model · branch[*] · $cost.

Context is shown as % of the Token Budget (handoff at BUDGET tokens, see
CLAUDE.md): yellow from WARN, red from BUDGET. Inside tmux it also publishes the
token count for ~/.local/bin/agent-ctx (pane-border meter). Reads the statusLine
JSON payload on stdin (schema: code.claude.com/docs/en/statusline). Never
raises: a bad payload prints a minimal line instead of breaking the UI.
"""

from __future__ import annotations

import json
import subprocess
import sys

BUDGET = 120_000  # handoff point (Token Budget rule); keep in sync with ~/.local/bin/agent-ctx
WARN = 80_000
RESET, DIM, YELLOW, RED, GREEN = "\033[0m", "\033[2m", "\033[33m", "\033[31m", "\033[32m"


def ctx_tokens(ctx: dict) -> int | None:
    cu = ctx.get("current_usage")
    if isinstance(cu, dict):
        n = sum(
            int(cu.get(k) or 0)
            for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")
        )
        if n:
            return n
    pct, size = ctx.get("used_percentage"), ctx.get("context_window_size")
    if pct is not None and size:
        return int(float(pct) * float(size) / 100)
    return None


def ctx_segment(tokens: int | None) -> str:
    if tokens is None:
        return f"{DIM}ctx --{RESET}"
    color = RED if tokens >= BUDGET else YELLOW if tokens >= WARN else GREEN
    return f"{color}ctx {round(100 * tokens / BUDGET)}%{RESET} {DIM}{tokens // 1000}k/{BUDGET // 1000}k{RESET}"


def git_segment(cwd: str | None) -> str | None:
    if not cwd:
        return None
    try:
        branch = subprocess.run(
            ["git", "-C", cwd, "branch", "--show-current"],
            capture_output=True, text=True, timeout=0.5, check=False,
        ).stdout.strip()
        if not branch:
            return None
        dirty = subprocess.run(
            ["git", "-C", cwd, "status", "--porcelain", "--untracked-files=no"],
            capture_output=True, text=True, timeout=0.5, check=False,
        ).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return None
    return branch + ("*" if dirty else "")


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        print("ctx --")
        return
    tokens = ctx_tokens(data.get("context_window") or {})
    parts = [ctx_segment(tokens)]
    model = (data.get("model") or {}).get("display_name")
    if model:
        parts.append(model)
    branch = git_segment((data.get("workspace") or {}).get("current_dir") or data.get("cwd"))
    if branch:
        parts.append(branch)
    cost = (data.get("cost") or {}).get("total_cost_usd")
    if cost is not None:
        parts.append(f"${float(cost):.2f}")
    print(f" {DIM}·{RESET} ".join(parts))


if __name__ == "__main__":
    main()

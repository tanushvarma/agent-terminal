# agent-terminal

A keyboard-driven tmux + WezTerm + Neovim workstation built for running several AI coding agents (Claude Code, Gemini/Antigravity CLI) side by side, and seeing what each one costs while it works.

It is the terminal layer of my agent tooling: [orchestrator](https://github.com/tanushvarma/orchestrator) runs the agents, [diffgate](https://github.com/tanushvarma/diffgate) gates their edits, [command-deck](https://github.com/tanushvarma/command-deck) steers them from a phone, and this repo is where they all live on screen.

## What's interesting here

- **Per-pane context meter.** `bin/agent-ctx` runs from tmux's `pane-border-format`. It detects whether a Claude Code or Antigravity process runs in the pane, reads its live token count from the status line or session log, and draws `ctx 64% · 77k/120k` in the pane's top border, going green to yellow to red against a hand-off budget. Panes without an agent show nothing.
- **Claude Code status line.** `claude/statusline.py` renders the same budget meter inside Claude Code and caches the count, so the tmux meter doesn't re-parse the screen.
- **Cross-tab agent notifications.** `bin/agent-notify` is a Stop/Notification hook for both CLIs. It finds the tmux pane that finished, shows an interactive popup to jump back to it, de-duplicates with lock files, and sends a phone push only once you've been idle for 60 seconds.
- **One-key agent workspace.** `<prefix> A` (`bin/devmux`) builds a 7-window session (editor, orchestrator, worker HUD, GitHub dashboard, token usage, focus/recap and local-model chat), adding only the windows that are missing.
- **Context-aware backgrounds.** tmux reports the active window name to WezTerm over an OSC 1337 user var (`bin/tmux-sync-bg`). WezTerm then swaps its frosted-glass background per window, so you can tell editor, agents and GitHub apart at a glance.
- **Lean orchestrator launch.** `bin/orch-claude` starts Claude Code with an explicit tool allowlist and no MCP servers, which cuts the baseline context from about 48k to about 22k tokens.

## Layout

```
tmux/tmux.conf        vi copy mode, popups (lazygit, yazi, btop, sesh), TPM plugins, glass status bar
wezterm/wezterm.lua   WebGPU, 120 fps, glass blur, per-tmux-window backgrounds, macOS + Windows/WSL
nvim/init.lua         lazy.nvim, LSP, Telescope, Neo-tree, gitsigns, Diffview, ruff format-on-save
bin/                  agent-ctx, agent-notify, devmux, tmux-sync-bg, orch-claude
claude/statusline.py  Claude Code status line with the context-budget meter
cheatsheet.md         keybindings, opened with <prefix> H or <space>?
```

## Install

```bash
git clone https://github.com/tanushvarma/agent-terminal.git ~/agent-terminal
cd ~/agent-terminal
./install.sh --dry-run   # show what would be linked
./install.sh             # symlink into $HOME; existing files are backed up as *.bak-<timestamp>
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm   # then <prefix> I inside tmux
```

Then point Claude Code at the status line in `~/.claude/settings.json`:

```json
{ "statusLine": { "type": "command", "command": "~/.claude/bin/statusline.py" } }
```

**Requirements:** tmux 3.4 or newer, WezTerm, Neovim 0.10 or newer, Python 3.10 or newer. The popups use lazygit, yazi, btop, sesh, fzf and zoxide when they're installed. Tested on macOS and WSL Ubuntu; `agent-notify` is macOS-only because it reads macOS idle time and posts native banners.

**Optional settings**

| Variable | Default | Used by |
|---|---|---|
| `ORCH_HOME` | `~/Workspace/orchestrator` | devmux, the status bar and `<prefix> F` |
| `AGENT_TERMINAL_CHEATSHEET` | `~/.config/agent-terminal/cheatsheet.md` | `<prefix> H`, `<space>?` |

Wallpapers aren't included. Put PNGs named `misty-forest.png`, `sakura-editor.png`, `hellfire-editor.png`, `ocean-github.png`, `aurora-usage.png`, `alpine-frost-mountains.png` and `chill.png` in `~/.config/wezterm/`. Any that are missing fall back to the flat theme color.

## Keybindings

See [cheatsheet.md](cheatsheet.md).

## License

[MIT](LICENSE)

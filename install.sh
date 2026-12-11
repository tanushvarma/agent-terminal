#!/usr/bin/env bash
# Symlink agent-terminal configs into $HOME. Existing files are moved to *.bak-<timestamp>.
# Usage: ./install.sh [--dry-run]
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
DRY=0; [[ "${1:-}" == "--dry-run" ]] && DRY=1
STAMP="$(date +%Y%m%d-%H%M%S)"

link() {
  local src="$REPO/$1" dst="$2"
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then echo "ok      $dst"; return; fi
  if [[ $DRY -eq 1 ]]; then echo "would   $dst -> $src"; return; fi
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" || -L "$dst" ]]; then mv "$dst" "$dst.bak-$STAMP"; echo "backup  $dst.bak-$STAMP"; fi
  ln -s "$src" "$dst"; echo "linked  $dst"
}

link tmux/tmux.conf        "$HOME/.tmux.conf"
link wezterm/wezterm.lua   "$HOME/.config/wezterm/wezterm.lua"
link nvim/init.lua         "$HOME/.config/nvim/init.lua"
link cheatsheet.md         "$HOME/.config/agent-terminal/cheatsheet.md"
for f in agent-ctx agent-notify devmux tmux-sync-bg orch-claude; do link "bin/$f" "$HOME/.local/bin/$f"; done
link claude/statusline.py  "$HOME/.claude/bin/statusline.py"

if [[ $DRY -eq 0 && ! -d "$HOME/.tmux/plugins/tpm" ]]; then
  echo "TPM not found. Install it with:"
  echo "  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm   # then <prefix> I inside tmux"
fi

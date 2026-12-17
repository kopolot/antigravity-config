#!/usr/bin/env bash
set -euo pipefail

SKIP_PLUGINS="${SKIP_PLUGINS:-0}"

usage() {
  cat <<'EOF'
Usage: update.sh [--skip-plugins]

Update antigravity-config, refresh symlinks and routing settings via install.sh,
and pull updates for all git-backed plugins in ~/.gemini/config/plugins/.

Options:
  --skip-plugins  Pass --skip-plugins to install.sh
  -h, --help      Show this help message and exit
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-plugins)
      SKIP_PLUGINS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

resolve_script_dir() {
  local src="${BASH_SOURCE[0]}"
  while [[ -L "$src" ]]; do
    local dir
    dir="$(cd -- "$(dirname -- "$src")" && pwd)"
    src="$(readlink -- "$src")"
    [[ "$src" != /* ]] && src="$dir/$src"
  done
  cd -- "$(dirname -- "$src")" && pwd
}

REPO_DIR="$(resolve_script_dir)"
GEMINI_DIR="${GEMINI_DIR:-$HOME/.gemini}"
LOCAL_BIN="${LOCAL_BIN:-$HOME/.local/bin}"

if [[ -d "$REPO_DIR/.git" ]]; then
  printf '%s\n' '-> Updating antigravity-config...'
  git -C "$REPO_DIR" pull --rebase --autostash
fi

printf '%s\n' '-> Refreshing links and plugins...'
if [[ "$SKIP_PLUGINS" == "1" ]]; then
  GEMINI_DIR="$GEMINI_DIR" LOCAL_BIN="$LOCAL_BIN" bash "$REPO_DIR/install.sh" --skip-plugins
else
  GEMINI_DIR="$GEMINI_DIR" LOCAL_BIN="$LOCAL_BIN" bash "$REPO_DIR/install.sh"
fi

shopt -s nullglob
for plugin_dir in "$GEMINI_DIR"/config/plugins/*; do
  if [[ -d "$plugin_dir/.git" ]]; then
    name="$(basename -- "$plugin_dir")"
    printf -- '-> Updating plugin %s...\n' "$name"
    git -C "$plugin_dir" pull --ff-only || printf '   (skipped: %s has local changes or non-ff branch)\n' "$name"
  fi
done

printf 'All updated.\n'

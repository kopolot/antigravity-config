#!/usr/bin/env bash
set -euo pipefail

SKIP_PLUGINS="${SKIP_PLUGINS:-0}"

usage() {
  cat <<'EOF'
Usage: install.sh [--skip-plugins]

Options:
  --skip-plugins  Skip cloning external git plugins into ~/.gemini/config/plugins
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

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
GEMINI_DIR="${GEMINI_DIR:-$HOME/.gemini}"
LOCAL_BIN="${LOCAL_BIN:-$HOME/.local/bin}"
BACKUP_DIR="$GEMINI_DIR/backups/antigravity-config-$(date +%Y%m%d-%H%M%S)-$$"

install_link() {
  local source="$1" target="$2"
  mkdir -p -- "$(dirname -- "$target")"

  if [[ -L "$target" ]] && [[ "$(readlink -- "$target")" == "$source" ]]; then
    printf 'Already linked: %s\n' "$target"
    return
  fi

  if [[ -e "$target" || -L "$target" ]]; then
    mkdir -p -- "$BACKUP_DIR"
    local relative="${target#"$GEMINI_DIR"/}"
    if [[ "$relative" == "$target" ]]; then
      relative="external/$(basename -- "$target")"
    fi
    mkdir -p -- "$(dirname -- "$BACKUP_DIR/$relative")"
    mv -- "$target" "$BACKUP_DIR/$relative"
    printf 'Backed up: %s\n' "$target"
  fi

  ln -s -- "$source" "$target"
  printf 'Linked: %s -> %s\n' "$target" "$source"
}

cleanup_old_link() {
  local target="$1"
  if [[ -L "$target" ]] && [[ "$(readlink -- "$target")" == "$REPO_DIR/"* ]]; then
    rm -- "$target"
    printf 'Removed deprecated link: %s\n' "$target"
  fi
}

# Global instructions and custom agents
install_link "$REPO_DIR/config/AGENTS.md" "$GEMINI_DIR/config/AGENTS.md"
install_link "$REPO_DIR/config/agents/code-reviewer-neon.md" "$GEMINI_DIR/config/agents/code-reviewer-neon.md"
install_link "$REPO_DIR/config/agents/review-fixer-hydrogen.md" "$GEMINI_DIR/config/agents/review-fixer-hydrogen.md"
install_link "$REPO_DIR/config/agents/explore-lite.md" "$GEMINI_DIR/config/agents/explore-lite.md"

# Remove deprecated skill links from earlier versions if they still point into this repo
cleanup_old_link "$GEMINI_DIR/config/skills/requesting-code-review"
cleanup_old_link "$GEMINI_DIR/config/skills/receiving-code-review"

# Custom workflow skills (unique names avoid duplicate-source collisions with plugins)
install_link "$REPO_DIR/skills/review-neon" "$GEMINI_DIR/config/skills/review-neon"
install_link "$REPO_DIR/skills/fix-review-hydrogen" "$GEMINI_DIR/config/skills/fix-review-hydrogen"
install_link "$REPO_DIR/skills/neonplan" "$GEMINI_DIR/config/skills/neonplan"

# CLI routing wrappers and update helper
install_link "$REPO_DIR/bin/agy-review" "$LOCAL_BIN/agy-review"
install_link "$REPO_DIR/bin/agy-receive-review" "$LOCAL_BIN/agy-receive-review"
install_link "$REPO_DIR/bin/agy-fast" "$LOCAL_BIN/agy-fast"
install_link "$REPO_DIR/update.sh" "$LOCAL_BIN/agy-update"

# External plugins
install_plugin() {
  local name="$1" url="$2"
  local target="$GEMINI_DIR/config/plugins/$name"

  if [[ -d "$target/.git" ]]; then
    printf 'Plugin already installed: %s\n' "$name"
  elif [[ -e "$target" ]]; then
    printf 'Warning: %s exists and is not a git repo; skipping.\n' "$target" >&2
  elif ! command -v git >/dev/null 2>&1; then
    printf 'git not found: install plugin %s (%s) manually into %s\n' "$name" "$url" "$target" >&2
  else
    mkdir -p -- "$GEMINI_DIR/config/plugins"
    printf 'Installing plugin %s...\n' "$name"
    git clone --depth 1 -- "$url" "$target"
  fi
}

if [[ "$SKIP_PLUGINS" != "1" ]]; then
  install_plugin "superpowers" "https://github.com/obra/superpowers.git"
  install_plugin "trello" "https://github.com/atlassian/trello-mcp-server.git"
else
  printf 'Skipping plugin installation (--skip-plugins)\n'
fi

# Configure Orchestrator (Neon Medium + Hydrogen Medium) in settings.json without clobbering user settings
SETTINGS="$GEMINI_DIR/antigravity-cli/settings.json"
ROUTING_TEMPLATE="$REPO_DIR/config/settings.routing.json"

if ! command -v jq >/dev/null 2>&1; then
  printf 'jq not found: set "model" and "orchestrator" manually in %s using %s\n' "$SETTINGS" "$ROUTING_TEMPLATE"
elif [[ ! -e "$SETTINGS" ]]; then
  mkdir -p -- "$(dirname -- "$SETTINGS")"
  cp -- "$ROUTING_TEMPLATE" "$SETTINGS"
  chmod 600 "$SETTINGS"
  printf 'Created %s from %s\n' "$SETTINGS" "$ROUTING_TEMPLATE"
else
  if ! jq empty "$SETTINGS" >/dev/null 2>&1; then
    printf 'Error: %s contains invalid JSON; aborting settings update.\n' "$SETTINGS" >&2
    exit 1
  fi

  is_configured="$(
    jq -r '
      (.model == "Orchestrator (Neon)") and
      (.orchestrator.planner == "Gemini 4 Neon (Medium)") and
      (.orchestrator.executor == "Gemini 4 Hydrogen (Medium)")
    ' "$SETTINGS"
  )"

  if [[ "$is_configured" == "true" ]]; then
    printf 'Settings already configured: %s\n' "$SETTINGS"
  else
    mkdir -p -- "$BACKUP_DIR"
    cp -p -- "$SETTINGS" "$BACKUP_DIR/settings.json"
    tmp="$(mktemp "$SETTINGS.XXXXXX")"
    jq --slurpfile routing "$ROUTING_TEMPLATE" '
      .model = $routing[0].model |
      .orchestrator = ((.orchestrator // {}) * $routing[0].orchestrator)
    ' "$SETTINGS" > "$tmp"
    chmod 600 "$tmp"
    mv -- "$tmp" "$SETTINGS"
    printf 'Updated routing in %s\n' "$SETTINGS"
  fi
fi

if [[ -d "$BACKUP_DIR" ]]; then
  printf '\nPrevious configuration saved at: %s\n' "$BACKUP_DIR"
fi

printf '\nDone. Start a new Antigravity session or run `agy agents` to verify.\n'

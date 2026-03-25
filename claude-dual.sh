# ─── Claude Code dual-account setup ──────────────────────────────────────────
# Add this to your ~/.zshrc or ~/.bashrc
#
# Rules:
#   user-scope    → install in primary, symlink (agents/skills/plugins) or duplicate (MCPs) to secondary
#   project-scope → install only for the account currently invoking, in that project only
#                   No cross-account sync, no symlinks
#
# Edit the two directory paths at the bottom to match your setup.
# ─────────────────────────────────────────────────────────────────────────────

# ── Config ──
# Change these to your actual directory names
CLAUDE_PRIMARY="$HOME/.claude-primary"
CLAUDE_SECONDARY="$HOME/.claude-secondary"

# ── Sync symlinks from primary → secondary ──
_claude_sync_links() {
  # Plugins
  rm -f "$CLAUDE_SECONDARY/plugins" 2>/dev/null
  rm -rf "$CLAUDE_SECONDARY/plugins" 2>/dev/null
  ln -sf "$CLAUDE_PRIMARY/plugins" "$CLAUDE_SECONDARY/plugins"

  # Agents
  if [ -d "$CLAUDE_PRIMARY/agents" ]; then
    rm -f "$CLAUDE_SECONDARY/agents" 2>/dev/null
    ln -sf "$CLAUDE_PRIMARY/agents" "$CLAUDE_SECONDARY/agents"
  fi

  # Skills
  if [ -d "$CLAUDE_PRIMARY/skills" ]; then
    rm -f "$CLAUDE_SECONDARY/skills" 2>/dev/null
    ln -sf "$CLAUDE_PRIMARY/skills" "$CLAUDE_SECONDARY/skills"
  fi

  # Settings (idempotent — only if not already a symlink)
  if [ ! -L "$CLAUDE_SECONDARY/settings.json" ]; then
    ln -sf "$CLAUDE_PRIMARY/settings.json" "$CLAUDE_SECONDARY/settings.json"
  fi
}

# ── Main wrapper — routes commands to the right account(s) ──
_claude_run() {
  local config_dir="$1"; shift

  if [[ "$1" == "mcp" && "$2" == "add" ]]; then
    # Parse MCP name: first non-flag, non-flag-value arg after "mcp add"
    local mcp_name="unknown"
    local args=("$@")
    local i=2
    while [[ $i -lt ${#args[@]} ]]; do
      local arg="${args[$i]}"
      if [[ "$arg" == "--transport" || "$arg" == "--scope" || "$arg" == "--header" ]]; then
        ((i+=2))  # skip flag and its value
      elif [[ "$arg" == --* ]]; then
        ((i+=1))  # skip boolean flag
      else
        mcp_name="$arg"
        break
      fi
    done

    if [[ "$*" == *"--scope user"* ]]; then
      echo "→ Installing user-scoped MCP '${mcp_name}' in primary..."
      CLAUDE_CONFIG_DIR="$CLAUDE_PRIMARY" command claude "$@"
      echo "→ Duplicating MCP in secondary..."
      CLAUDE_CONFIG_DIR="$CLAUDE_SECONDARY" command claude "$@"
    else
      echo "→ Installing project-local MCP '${mcp_name}' for $(basename "$PWD") only..."
      CLAUDE_CONFIG_DIR="$config_dir" command claude "$@"
    fi

  elif [[ "$1" == "plugin" && "$2" == "install" ]]; then
    local plugin_name="${3:-unknown}"
    echo "→ Installing plugin '${plugin_name}' in primary + symlinking to secondary..."
    CLAUDE_CONFIG_DIR="$CLAUDE_PRIMARY" command claude "$@"
    _claude_sync_links

  else
    CLAUDE_CONFIG_DIR="$config_dir" command claude "$@"
  fi
}

# ── Register a manually-created agent, skill, or hook ──
claude-register() {
  local type="$1" name="$2" desc="${3:-no description}"
  if [[ -z "$type" || -z "$name" ]]; then
    echo "Usage: claude-register <agent|skill|hook> <name> [description]"
    return 1
  fi
  echo "→ Registered [$type] $name: $desc"
  _claude_sync_links
}

# ── Account aliases ──
# Edit these paths to match your directory names
function claude     { _claude_run "$CLAUDE_PRIMARY" "$@" }
function claude-alt { _claude_run "$CLAUDE_SECONDARY" "$@" }

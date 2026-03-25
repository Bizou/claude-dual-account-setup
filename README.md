# Claude Code Dual Account Setup

Run two Claude Code accounts on the same machine — one primary, one secondary — with shared agents, skills, and plugins via symlinks, and MCPs duplicated to both.

## Why

- **Work + personal**: keep billing separate, share your tooling
- **Two clients**: each on their own Claude org, same dev machine
- **Team + solo**: org account for work, personal account for side projects

## How it works

```
~/.claude-primary/          ← Primary account (source of truth)
  ├── agents/               ← Your agents live here
  ├── skills/               ← Your skills live here
  ├── plugins/              ← Your plugins live here
  ├── tools/                ← Your tools live here
  ├── settings.json         ← Shared settings
  └── CLAUDE.md             ← Global instructions

~/.claude-secondary/        ← Secondary account
  ├── agents    → symlink to primary
  ├── skills    → symlink to primary
  ├── plugins   → symlink to primary
  ├── settings.json → symlink to primary
  └── CLAUDE.md             ← Can be different or symlinked
```

**What gets symlinked** (shared, edit once):
- `agents/` — agent definitions
- `skills/` — skill definitions
- `plugins/` — installed plugins + cache
- `settings.json` — plugin toggles, model, effort level

**What gets duplicated** (installed separately in each account):
- **User-scoped MCPs** — MCP configs are account-specific, can't be symlinked. The shell function handles this automatically.

**What stays independent**:
- **Project-scoped MCPs** — installed per-project via `.mcp.json`, both accounts see them automatically
- Session data, debug logs, file history — account-specific, no sharing needed

## Setup

### 1. Create both config directories

Claude Code creates its config dir on first run. Run each account once:

```bash
CLAUDE_CONFIG_DIR=~/.claude-primary claude --version
CLAUDE_CONFIG_DIR=~/.claude-secondary claude --version
```

### 2. Add the shell functions

Add the contents of [`claude-dual.sh`](claude-dual.sh) to your `~/.zshrc` (or `~/.bashrc`).

Then edit the two lines at the bottom to match your directory names:

```bash
function claude     { _claude_run ~/.claude-primary "$@" }
function claude-alt { _claude_run ~/.claude-secondary "$@" }
```

Reload your shell:

```bash
source ~/.zshrc
```

### 3. Create initial symlinks

Run the sync once to set up all symlinks:

```bash
_claude_sync_links
```

### 4. Assign accounts to editors (optional)

If you use two editors, point each at a different account:

| Editor | Config dir | How to set |
|--------|-----------|------------|
| Cursor | `~/.claude-primary` | `CLAUDE_CONFIG_DIR` in Cursor's terminal profile |
| VS Code | `~/.claude-secondary` | `CLAUDE_CONFIG_DIR` in VS Code's terminal profile |

Or use the shell aliases — `claude` for primary, `claude-alt` for secondary.

## Daily usage

### Regular commands

```bash
claude "fix the login bug"          # Uses primary account
claude-alt "fix the login bug"      # Uses secondary account
```

### Installing plugins

```bash
claude plugin install superpowers@claude-plugins-official
# Automatically installs in primary, symlink makes it visible to secondary
```

### Installing user-scoped MCPs

```bash
claude mcp add --scope user --transport stdio context7 -- npx -y @upstash/context7-mcp
# Automatically installed in BOTH accounts (duplicated, not symlinked)
```

### Installing project-scoped MCPs

```bash
claude mcp add --scope project --transport http supabase "https://mcp.supabase.com/mcp?project_ref=abc123"
# Installed in .mcp.json in the project directory — both accounts see it automatically
```

### Registering a manually-created agent/skill

```bash
claude-register agent my-agent "Does something useful"
claude-register skill my-skill "A new skill"
```

## How the shell function works

The `_claude_run` wrapper intercepts `claude` commands and routes them correctly:

| Command | What happens |
|---------|-------------|
| `claude mcp add --scope user ...` | Installs in primary, then duplicates to secondary |
| `claude mcp add --scope project ...` | Installs in current project only (no duplication) |
| `claude plugin install ...` | Installs in primary, symlink covers secondary |
| `claude <anything else>` | Runs with the calling account's config dir |

## Files

| File | Description |
|------|-------------|
| [`claude-dual.sh`](claude-dual.sh) | Shell functions to add to your `.zshrc` |
| [`README.md`](README.md) | This file |

## Troubleshooting

**"Plugin not found" in secondary account**
Run `_claude_sync_links` to re-create the symlinks. This can happen if the plugin directory was recreated.

**MCP works in primary but not secondary**
User-scoped MCPs must be installed in both accounts. Run the `claude mcp add` command via the `claude` alias (not raw `command claude`) so the wrapper duplicates it.

**Settings out of sync**
Settings.json is symlinked — if it's not, run `_claude_sync_links`. If you need different settings per account, remove the symlink and maintain two files.

## License

MIT

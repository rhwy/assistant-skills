# Assistant Skills

Shared skills for AI assistants (Tonto, Alfred, and others).

## Installation

### From local path (Clawdbot)

Add to your Clawdbot config:

```yaml
skills:
  local:
    - /path/to/assistant-skills/channels
```

Or symlink into your skills directory:

```bash
ln -s /path/to/assistant-skills/channels ~/.clawdbot/skills/channels
```

## Available Skills

### channels

Git-like conversation channel management for multi-agent workspaces.

**Features:**
- Branch channels from parents (like git branches)
- Commit checkpoints with summaries
- Merge completed work back to parent
- Multi-agent support (shared via Dropbox)
- Human-readable (Markdown + JSON)

**Operations:**
- `branch` — Create child channel from parent
- `commit` — Save checkpoint since last commit
- `merge` — Archive + summarize to parent
- `checkout` — Switch agent's active channel
- `list` — Show channel tree

**Shared Storage:**
```
{ASSISTANTS_HOME}/
├── channels/           # Channel folders
│   ├── _registry.json  # Channel index
│   └── {name}/
│       ├── channel.json
│       ├── context.md
│       └── commits/
├── agents/             # Agent state
├── transcripts/        # Full conversation logs
├── archives/           # Merged channel archives
└── daily/              # Cross-cutting daily notes
```

See `channels/SKILL.md` for full documentation.

## Configuration

Set `ASSISTANTS_HOME` environment variable or use default:
- macOS: `~/Library/CloudStorage/Dropbox/CommonContext/Assistants`

## Contributing

Add new skills as subfolders with a `SKILL.md` following the [Clawdbot skill conventions](https://docs.clawd.bot).

## License

MIT

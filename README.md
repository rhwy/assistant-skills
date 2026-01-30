# Assistant Skills

Shared skills for AI assistants.

## Installation

### From local path (Clawdbot)

Symlink into your skills directory:

```bash
ln -s /path/to/assistant-skills/channels ~/.clawdbot/skills/channels
```

Or add to your Clawdbot config.

## Available Skills

### channels

Git-like conversation channel management for multi-agent workspaces.

**Features:**
- Branch channels from parents (like git branches)
- Commit checkpoints with summaries
- Merge completed work back to parent
- Multi-agent support (shared via cloud sync)
- Human-readable (Markdown + JSON)

**Quick Start:**

```bash
# Initial setup (interactive)
./channels/scripts/channel-setup.sh

# Set environment variable (add to shell profile)
export ASSISTANTS_HOME="/path/to/your/synced/folder"

# Use the channel scripts
./channels/scripts/channel-list.sh
./channels/scripts/channel-branch.sh parent child "Description"
./channels/scripts/channel-commit.sh channel "Summary of work"
./channels/scripts/channel-merge.sh child
```

**Structure after setup:**
```
{ASSISTANTS_HOME}/
├── config.json         # Shared configuration
├── channels/           # Channel folders
│   ├── _registry.json  # Channel index
│   └── {name}/
│       ├── channel.json
│       ├── context.md
│       └── commits/
├── agents/             # Agent state files
├── transcripts/        # Full conversation logs
├── archives/           # Merged channel archives
└── daily/              # Cross-cutting daily notes
```

See `channels/SKILL.md` for full documentation.

## Contributing

Add new skills as subfolders with a `SKILL.md` following [Clawdbot skill conventions](https://docs.clawd.bot).

## License

MIT

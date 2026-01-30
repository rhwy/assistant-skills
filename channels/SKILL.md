---
name: channels
description: "Git-like conversation channel management for multi-agent workspaces. Use when organizing work into isolated streams, branching topics, committing progress checkpoints, or merging completed work. Supports multiple agents sharing channels via Dropbox sync."
---

# Channels Skill

Manage conversation channels like git branches — branch, commit, merge.

## Setup

**Shared storage location** (set in TOOLS.md or env):
```
ASSISTANTS_HOME=/Users/rui/Library/CloudStorage/Dropbox/CommonContext/Assistants
```

## Structure

```
{ASSISTANTS_HOME}/
├── channels/
│   ├── _registry.json      # Channel index
│   └── {channel-name}/
│       ├── channel.json    # Metadata
│       ├── context.md      # Working context
│       └── commits/        # Checkpoints (UTC timestamps)
├── agents/{name}.json      # Agent state
├── transcripts/            # Full logs
├── archives/               # Merged archives
└── daily/                  # Cross-cutting notes
```

## Operations

### List Channels

```bash
cat "$ASSISTANTS_HOME/channels/_registry.json" | jq '.channels | to_entries[] | "\(.key) [\(.value.status)] <- \(.value.parent // "root")"'
```

### Branch

Create child channel from parent:

```bash
# Use script
./scripts/channel-branch.sh parent-name child-name "Description"
```

Or manually:
1. Create folder: `channels/{child-name}/commits/`
2. Create `channel.json` with `"parent": "#parent-name"`
3. Create `context.md` noting the parent
4. Add to `_registry.json`

### Checkout

Update agent's current channel:

```bash
# Update agents/{agent}.json
jq '.currentChannel = "#channel-name" | .lastActive = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"' \
  "$ASSISTANTS_HOME/agents/tonto.json" > tmp && mv tmp "$ASSISTANTS_HOME/agents/tonto.json"
```

### Commit

Save checkpoint with summary of work since last commit:

```bash
# Use script
./scripts/channel-commit.sh channel-name "Summary of work done"
```

Or manually:
1. Create `commits/{UTC-timestamp}.md` with:
   - Work done since last commit
   - Key decisions/outputs
   - Links to artifacts
2. Update `channel.json` lastCommit field

**Commit format:**
```markdown
# Commit: {UTC-timestamp}

## Context
Brief description of the channel's purpose

## Work Done
- Item 1
- Item 2

## Outputs
- file1.md
- file2.json

## Next
- Pending items
```

### Merge

Archive completed work and send summary to parent:

```bash
# Use script
./scripts/channel-merge.sh child-name
```

Or manually:
1. Export full transcript to `archives/{channel}_{timestamp}.md`
2. Write summary to parent's `context.md`
3. Set `channel.json` status to "merged", add `mergedAt` timestamp
4. Update `_registry.json` status

## channel.json Schema

```json
{
  "name": "#channel-name",
  "description": "What this channel is for",
  "type": "branch",
  "parent": "#parent-name",
  "status": "active|paused|merged",
  "created": "2026-01-30T00:00:00Z",
  "workdir": "/path/to/working/directory",
  "docs": ["[[ObsidianNote]]", "/full/path/file.md"],
  "lastCommit": "2026-01-30T00-00-00Z",
  "activeAgents": ["tonto"],
  "mergedAt": null
}
```

## Agent State

Each agent maintains `agents/{name}.json`:

```json
{
  "name": "Tonto",
  "host": "MacBook",
  "currentChannel": "#general",
  "lastActive": "2026-01-30T00:00:00Z",
  "capabilities": ["local-access", "telegram"]
}
```

## Best Practices

1. **Commit often** — Before pausing work, before context fills up
2. **Branch for focus** — New topic? Branch it, merge when done
3. **Keep context.md current** — It's the live working state
4. **UTC timestamps everywhere** — Universal, no timezone confusion
5. **Human-readable** — All files browsable in Finder/editor

#!/bin/bash
# channel-branch.sh - Create a child channel from a parent
# Usage: channel-branch.sh <parent-name> <child-name> "<description>"

set -e

ASSISTANTS_HOME="${ASSISTANTS_HOME:-$HOME/Library/CloudStorage/Dropbox/CommonContext/Assistants}"
PARENT="$1"
CHILD="$2"
DESC="$3"
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [[ -z "$PARENT" || -z "$CHILD" || -z "$DESC" ]]; then
  echo "Usage: channel-branch.sh <parent-name> <child-name> \"<description>\""
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHILD"

if [[ -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHILD' already exists"
  exit 1
fi

# Create directory structure
mkdir -p "$CHANNEL_DIR/commits"

# Create channel.json
cat > "$CHANNEL_DIR/channel.json" << EOF
{
  "name": "#$CHILD",
  "description": "$DESC",
  "type": "branch",
  "parent": "#$PARENT",
  "status": "active",
  "created": "$TIMESTAMP",
  "workdir": null,
  "docs": [],
  "lastCommit": null,
  "activeAgents": []
}
EOF

# Create context.md
cat > "$CHANNEL_DIR/context.md" << EOF
# #$CHILD — Context

**Parent:** #$PARENT
**Created:** $TIMESTAMP

$DESC

---

*Ready to begin work.*
EOF

# Update registry
REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"
if [[ -f "$REGISTRY" ]]; then
  jq --arg name "#$CHILD" --arg path "$CHILD" --arg desc "$DESC" --arg parent "#$PARENT" \
    '.channels[$name] = {"path": $path, "description": $desc, "type": "branch", "parent": $parent, "status": "active"}' \
    "$REGISTRY" > "$REGISTRY.tmp" && mv "$REGISTRY.tmp" "$REGISTRY"
fi

echo "Created channel #$CHILD (branched from #$PARENT)"

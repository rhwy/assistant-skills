#!/bin/bash
# channel-branch.sh - Create a child channel from a parent
# Usage: channel-branch.sh <parent-name> <child-name> "<description>"

set -euo pipefail

# Check ASSISTANTS_HOME
if [[ -z "${ASSISTANTS_HOME:-}" ]]; then
  echo "Error: ASSISTANTS_HOME is not set"
  echo "Run channel-setup.sh first, or set the environment variable"
  exit 1
fi

if [[ ! -d "$ASSISTANTS_HOME/channels" ]]; then
  echo "Error: $ASSISTANTS_HOME/channels does not exist"
  echo "Run channel-setup.sh first"
  exit 1
fi

PARENT="${1:-}"
CHILD="${2:-}"
DESC="${3:-}"
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [[ -z "$PARENT" || -z "$CHILD" || -z "$DESC" ]]; then
  echo "Usage: channel-branch.sh <parent-name> <child-name> \"<description>\""
  echo ""
  echo "Example: channel-branch.sh project project-feature \"Work on feature X\""
  exit 1
fi

# Sanitize input - only allow alphanumeric, dash, underscore
if [[ ! "$CHILD" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  echo "Error: Channel name must contain only letters, numbers, dashes, and underscores"
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHILD"
PARENT_DIR="$ASSISTANTS_HOME/channels/$PARENT"

if [[ ! -d "$PARENT_DIR" ]]; then
  echo "Error: Parent channel '$PARENT' does not exist"
  exit 1
fi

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
  # Use temp file for atomic update
  TEMP_FILE=$(mktemp)
  jq --arg name "#$CHILD" --arg path "$CHILD" --arg desc "$DESC" --arg parent "#$PARENT" \
    '.channels[$name] = {"path": $path, "description": $desc, "type": "branch", "parent": $parent, "status": "active"}' \
    "$REGISTRY" > "$TEMP_FILE" && mv "$TEMP_FILE" "$REGISTRY"
fi

echo "Created channel #$CHILD (branched from #$PARENT)"
echo "Location: $CHANNEL_DIR"

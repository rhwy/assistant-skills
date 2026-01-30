#!/bin/bash
# channel-list.sh - List all channels as a tree
# Usage: channel-list.sh

ASSISTANTS_HOME="${ASSISTANTS_HOME:-$HOME/Library/CloudStorage/Dropbox/CommonContext/Assistants}"
REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"

if [[ ! -f "$REGISTRY" ]]; then
  echo "No channels found"
  exit 0
fi

echo "Channels:"
echo ""

# Get root channels first
jq -r '.channels | to_entries[] | select(.value.parent == null) | "  \(.key) [\(.value.status)]"' "$REGISTRY"

# Then children (simple one-level for now)
jq -r '.channels | to_entries[] | select(.value.parent != null) | "    └── \(.key) [\(.value.status)] <- \(.value.parent)"' "$REGISTRY"

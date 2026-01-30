#!/bin/bash
# channel-list.sh - List all channels as a tree
# Usage: channel-list.sh

set -euo pipefail

# Check ASSISTANTS_HOME
if [[ -z "${ASSISTANTS_HOME:-}" ]]; then
  echo "Error: ASSISTANTS_HOME is not set"
  echo "Run channel-setup.sh first, or set the environment variable"
  exit 1
fi

REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"

if [[ ! -f "$REGISTRY" ]]; then
  echo "No channels found. Run channel-setup.sh first."
  exit 0
fi

echo "Channels:"
echo ""

# Get root channels first
jq -r '.channels | to_entries[] | select(.value.parent == null) | "  \(.key) [\(.value.status)]"' "$REGISTRY" 2>/dev/null || true

# Then children (simple one-level display)
jq -r '.channels | to_entries[] | select(.value.parent != null) | "    └── \(.key) [\(.value.status)] <- \(.value.parent)"' "$REGISTRY" 2>/dev/null || true

echo ""

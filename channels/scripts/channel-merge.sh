#!/bin/bash
# channel-merge.sh - Merge a child channel into its parent
# Usage: channel-merge.sh <child-channel-name>

set -euo pipefail

# Check ASSISTANTS_HOME
if [[ -z "${ASSISTANTS_HOME:-}" ]]; then
  echo "Error: ASSISTANTS_HOME is not set"
  echo "Run channel-setup.sh first, or set the environment variable"
  exit 1
fi

CHILD="${1:-}"
TIMESTAMP=$(date -u +%Y-%m-%dT%H-%M-%SZ)

if [[ -z "$CHILD" ]]; then
  echo "Usage: channel-merge.sh <child-channel-name>"
  echo ""
  echo "Example: channel-merge.sh project-feature"
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHILD"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHILD' does not exist"
  exit 1
fi

if [[ ! -f "$CHANNEL_DIR/channel.json" ]]; then
  echo "Error: Channel '$CHILD' is missing channel.json"
  exit 1
fi

# Get parent from channel.json
PARENT=$(jq -r '.parent // empty' "$CHANNEL_DIR/channel.json" | sed 's/^#//')

if [[ -z "$PARENT" ]]; then
  echo "Error: Channel '$CHILD' has no parent (cannot merge root channel)"
  exit 1
fi

PARENT_DIR="$ASSISTANTS_HOME/channels/$PARENT"

if [[ ! -d "$PARENT_DIR" ]]; then
  echo "Error: Parent channel '$PARENT' does not exist"
  exit 1
fi

# Create archive directory
ARCHIVE_DIR="$ASSISTANTS_HOME/archives"
mkdir -p "$ARCHIVE_DIR"
ARCHIVE_FILE="$ARCHIVE_DIR/${CHILD}_${TIMESTAMP}.md"

# Build archive file
{
  echo "# Archive: #$CHILD"
  echo ""
  echo "**Merged to:** #$PARENT"
  echo "**Merged at:** $TIMESTAMP"
  echo ""
  echo "---"
  echo ""
  echo "## Context"
  echo ""
  if [[ -f "$CHANNEL_DIR/context.md" ]]; then
    cat "$CHANNEL_DIR/context.md"
  fi
  echo ""
  echo "---"
  echo ""
  echo "## Commits"
  
  # Add commits in chronological order
  if [[ -d "$CHANNEL_DIR/commits" ]]; then
    for commit in $(ls "$CHANNEL_DIR/commits"/*.md 2>/dev/null | sort); do
      if [[ -f "$commit" ]]; then
        echo ""
        cat "$commit"
        echo ""
      fi
    done
  fi
} > "$ARCHIVE_FILE"

# Append merge summary to parent's context.md
{
  echo ""
  echo "---"
  echo ""
  echo "## Merged: #$CHILD ($TIMESTAMP)"
  echo ""
  echo "See archive: \`archives/${CHILD}_${TIMESTAMP}.md\`"
  echo ""
} >> "$PARENT_DIR/context.md"

# Update child channel.json (atomic)
TEMP_FILE=$(mktemp)
jq --arg ts "$TIMESTAMP" '.status = "merged" | .mergedAt = $ts' \
  "$CHANNEL_DIR/channel.json" > "$TEMP_FILE" \
  && mv "$TEMP_FILE" "$CHANNEL_DIR/channel.json"

# Update registry (atomic)
REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"
if [[ -f "$REGISTRY" ]]; then
  TEMP_FILE=$(mktemp)
  jq --arg name "#$CHILD" '.channels[$name].status = "merged"' \
    "$REGISTRY" > "$TEMP_FILE" && mv "$TEMP_FILE" "$REGISTRY"
fi

echo "Merged #$CHILD into #$PARENT"
echo "Archive saved: $ARCHIVE_FILE"

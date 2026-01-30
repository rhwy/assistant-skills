#!/bin/bash
# channel-merge.sh - Merge a child channel into its parent
# Usage: channel-merge.sh <child-channel-name>

set -e

ASSISTANTS_HOME="${ASSISTANTS_HOME:-$HOME/Library/CloudStorage/Dropbox/CommonContext/Assistants}"
CHILD="$1"
TIMESTAMP=$(date -u +%Y-%m-%dT%H-%M-%SZ)

if [[ -z "$CHILD" ]]; then
  echo "Usage: channel-merge.sh <child-channel-name>"
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHILD"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHILD' does not exist"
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

# Create archive
ARCHIVE_DIR="$ASSISTANTS_HOME/archives"
mkdir -p "$ARCHIVE_DIR"
ARCHIVE_FILE="$ARCHIVE_DIR/${CHILD}_${TIMESTAMP}.md"

echo "# Archive: #$CHILD" > "$ARCHIVE_FILE"
echo "" >> "$ARCHIVE_FILE"
echo "**Merged to:** #$PARENT" >> "$ARCHIVE_FILE"
echo "**Merged at:** $TIMESTAMP" >> "$ARCHIVE_FILE"
echo "" >> "$ARCHIVE_FILE"
echo "---" >> "$ARCHIVE_FILE"
echo "" >> "$ARCHIVE_FILE"
echo "## Context" >> "$ARCHIVE_FILE"
cat "$CHANNEL_DIR/context.md" >> "$ARCHIVE_FILE"
echo "" >> "$ARCHIVE_FILE"
echo "---" >> "$ARCHIVE_FILE"
echo "" >> "$ARCHIVE_FILE"
echo "## Commits" >> "$ARCHIVE_FILE"
for commit in "$CHANNEL_DIR/commits"/*.md; do
  if [[ -f "$commit" ]]; then
    echo "" >> "$ARCHIVE_FILE"
    cat "$commit" >> "$ARCHIVE_FILE"
    echo "" >> "$ARCHIVE_FILE"
  fi
done

# Append merge summary to parent's context.md
echo "" >> "$PARENT_DIR/context.md"
echo "---" >> "$PARENT_DIR/context.md"
echo "" >> "$PARENT_DIR/context.md"
echo "## Merged: #$CHILD ($TIMESTAMP)" >> "$PARENT_DIR/context.md"
echo "" >> "$PARENT_DIR/context.md"
echo "See archive: \`archives/${CHILD}_${TIMESTAMP}.md\`" >> "$PARENT_DIR/context.md"
echo "" >> "$PARENT_DIR/context.md"

# Update child channel.json
jq --arg ts "$TIMESTAMP" '.status = "merged" | .mergedAt = $ts' \
  "$CHANNEL_DIR/channel.json" > "$CHANNEL_DIR/channel.json.tmp" \
  && mv "$CHANNEL_DIR/channel.json.tmp" "$CHANNEL_DIR/channel.json"

# Update registry
REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"
if [[ -f "$REGISTRY" ]]; then
  jq --arg name "#$CHILD" '.channels[$name].status = "merged"' \
    "$REGISTRY" > "$REGISTRY.tmp" && mv "$REGISTRY.tmp" "$REGISTRY"
fi

echo "Merged #$CHILD into #$PARENT"
echo "Archive: $ARCHIVE_FILE"

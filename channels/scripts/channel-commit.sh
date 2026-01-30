#!/bin/bash
# channel-commit.sh - Create a commit checkpoint for a channel
# Usage: channel-commit.sh <channel-name> "<summary>"

set -e

ASSISTANTS_HOME="${ASSISTANTS_HOME:-$HOME/Library/CloudStorage/Dropbox/CommonContext/Assistants}"
CHANNEL="$1"
SUMMARY="$2"
TIMESTAMP=$(date -u +%Y-%m-%dT%H-%M-%SZ)

if [[ -z "$CHANNEL" || -z "$SUMMARY" ]]; then
  echo "Usage: channel-commit.sh <channel-name> \"<summary>\""
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHANNEL"
COMMIT_FILE="$CHANNEL_DIR/commits/$TIMESTAMP.md"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHANNEL' does not exist"
  exit 1
fi

# Create commit file
cat > "$COMMIT_FILE" << EOF
# Commit: $TIMESTAMP

## Summary
$SUMMARY

## Work Done
<!-- Detail the work completed since last commit -->

## Outputs
<!-- List any files/artifacts created -->

## Next
<!-- What remains to be done -->
EOF

# Update channel.json lastCommit
jq --arg ts "$TIMESTAMP" '.lastCommit = $ts' \
  "$CHANNEL_DIR/channel.json" > "$CHANNEL_DIR/channel.json.tmp" \
  && mv "$CHANNEL_DIR/channel.json.tmp" "$CHANNEL_DIR/channel.json"

echo "Created commit $TIMESTAMP for #$CHANNEL"
echo "Edit: $COMMIT_FILE"

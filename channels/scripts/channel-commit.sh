#!/bin/bash
# channel-commit.sh - Create a commit checkpoint for a channel
# Usage: channel-commit.sh <channel-name> "<summary>"

set -euo pipefail

# Check ASSISTANTS_HOME
if [[ -z "${ASSISTANTS_HOME:-}" ]]; then
  echo "Error: ASSISTANTS_HOME is not set"
  echo "Run channel-setup.sh first, or set the environment variable"
  exit 1
fi

CHANNEL="${1:-}"
SUMMARY="${2:-}"
TIMESTAMP=$(date -u +%Y-%m-%dT%H-%M-%SZ)

if [[ -z "$CHANNEL" || -z "$SUMMARY" ]]; then
  echo "Usage: channel-commit.sh <channel-name> \"<summary>\""
  echo ""
  echo "Example: channel-commit.sh my-project \"Completed initial research\""
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHANNEL"
COMMIT_FILE="$CHANNEL_DIR/commits/$TIMESTAMP.md"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHANNEL' does not exist"
  exit 1
fi

if [[ ! -d "$CHANNEL_DIR/commits" ]]; then
  mkdir -p "$CHANNEL_DIR/commits"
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

# Update channel.json lastCommit (atomic update)
TEMP_FILE=$(mktemp)
jq --arg ts "$TIMESTAMP" '.lastCommit = $ts' \
  "$CHANNEL_DIR/channel.json" > "$TEMP_FILE" \
  && mv "$TEMP_FILE" "$CHANNEL_DIR/channel.json"

echo "Created commit $TIMESTAMP for #$CHANNEL"
echo "Edit commit details: $COMMIT_FILE"

#!/bin/bash
# channel-checkout.sh - Switch an agent's current channel
# Usage: channel-checkout.sh <agent-name> <channel-name>

set -euo pipefail

# Check ASSISTANTS_HOME
if [[ -z "${ASSISTANTS_HOME:-}" ]]; then
  echo "Error: ASSISTANTS_HOME is not set"
  echo "Run channel-setup.sh first, or set the environment variable"
  exit 1
fi

AGENT="${1:-}"
CHANNEL="${2:-}"
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [[ -z "$AGENT" || -z "$CHANNEL" ]]; then
  echo "Usage: channel-checkout.sh <agent-name> <channel-name>"
  echo ""
  echo "Example: channel-checkout.sh myagent project-feature"
  exit 1
fi

AGENT_FILE="$ASSISTANTS_HOME/agents/$AGENT.json"

if [[ ! -f "$AGENT_FILE" ]]; then
  echo "Error: Agent '$AGENT' does not exist"
  echo "Available agents:"
  ls -1 "$ASSISTANTS_HOME/agents/" 2>/dev/null | sed 's/\.json$//'
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHANNEL"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHANNEL' does not exist"
  echo ""
  echo "Available channels:"
  ./channel-list.sh 2>/dev/null || ls -1 "$ASSISTANTS_HOME/channels/" | grep -v _registry
  exit 1
fi

# Update agent's current channel (atomic)
TEMP_FILE=$(mktemp)
jq --arg channel "#$CHANNEL" --arg ts "$TIMESTAMP" \
  '.currentChannel = $channel | .lastActive = $ts' \
  "$AGENT_FILE" > "$TEMP_FILE" && mv "$TEMP_FILE" "$AGENT_FILE"

echo "Agent '$AGENT' now on #$CHANNEL"

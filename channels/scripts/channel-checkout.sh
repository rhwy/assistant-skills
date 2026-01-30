#!/bin/bash
# channel-checkout.sh - Switch an agent's current channel
# Usage: channel-checkout.sh <agent-name> <channel-name>

set -e

ASSISTANTS_HOME="${ASSISTANTS_HOME:-$HOME/Library/CloudStorage/Dropbox/CommonContext/Assistants}"
AGENT="$1"
CHANNEL="$2"
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [[ -z "$AGENT" || -z "$CHANNEL" ]]; then
  echo "Usage: channel-checkout.sh <agent-name> <channel-name>"
  exit 1
fi

AGENT_FILE="$ASSISTANTS_HOME/agents/$AGENT.json"

if [[ ! -f "$AGENT_FILE" ]]; then
  echo "Error: Agent '$AGENT' does not exist"
  exit 1
fi

CHANNEL_DIR="$ASSISTANTS_HOME/channels/$CHANNEL"

if [[ ! -d "$CHANNEL_DIR" ]]; then
  echo "Error: Channel '$CHANNEL' does not exist"
  exit 1
fi

# Update agent's current channel
jq --arg channel "#$CHANNEL" --arg ts "$TIMESTAMP" \
  '.currentChannel = $channel | .lastActive = $ts' \
  "$AGENT_FILE" > "$AGENT_FILE.tmp" && mv "$AGENT_FILE.tmp" "$AGENT_FILE"

echo "Agent '$AGENT' now on #$CHANNEL"

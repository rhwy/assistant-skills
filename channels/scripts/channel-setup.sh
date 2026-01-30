#!/bin/bash
# channel-setup.sh - Initial setup for channels skill
# Usage: channel-setup.sh

set -e

echo "=== Channels Skill Setup ==="
echo ""

# 1. Get ASSISTANTS_HOME
echo "Where should shared channel data be stored?"
echo "This should be a cloud-synced folder accessible by all agents."
echo "Examples: ~/Dropbox/Assistants, ~/Library/CloudStorage/iCloud/Assistants"
echo ""
read -p "ASSISTANTS_HOME path: " ASSISTANTS_HOME

# Expand ~ if present
ASSISTANTS_HOME="${ASSISTANTS_HOME/#\~/$HOME}"

if [[ -z "$ASSISTANTS_HOME" ]]; then
  echo "Error: Path is required"
  exit 1
fi

# 2. Get agent name
echo ""
echo "What is the name of this agent?"
echo "Each agent instance should have a unique name."
echo ""
read -p "Agent name: " AGENT_NAME

if [[ -z "$AGENT_NAME" ]]; then
  echo "Error: Agent name is required"
  exit 1
fi

# 3. Get host/machine name
echo ""
read -p "Host/machine name (optional, press Enter to use hostname): " HOST_NAME
HOST_NAME="${HOST_NAME:-$(hostname -s)}"

# 4. Get docs format preference
echo ""
echo "How should document references be stored?"
echo "  1) Full absolute paths (e.g., /Users/me/docs/file.md)"
echo "  2) Relative to a base path"
echo "  3) Custom format (you'll handle it manually)"
echo ""
read -p "Choice [1/2/3]: " DOCS_FORMAT

case "$DOCS_FORMAT" in
  1) DOCS_FORMAT="absolute" ;;
  2) 
    read -p "Base path for relative docs: " DOCS_BASE
    DOCS_FORMAT="relative"
    ;;
  3) DOCS_FORMAT="custom" ;;
  *) DOCS_FORMAT="absolute" ;;
esac

# Create directory structure
echo ""
echo "Creating directory structure..."
mkdir -p "$ASSISTANTS_HOME"/{channels,agents,transcripts,archives,daily}
mkdir -p "$ASSISTANTS_HOME/channels/general/commits"

# Create config.json
CONFIG_FILE="$ASSISTANTS_HOME/config.json"
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

cat > "$CONFIG_FILE" << EOF
{
  "version": 1,
  "created": "$TIMESTAMP",
  "docsFormat": "$DOCS_FORMAT",
  "docsBasePath": "${DOCS_BASE:-null}"
}
EOF

# Create _registry.json
REGISTRY="$ASSISTANTS_HOME/channels/_registry.json"
cat > "$REGISTRY" << EOF
{
  "version": 1,
  "created": "$TIMESTAMP",
  "channels": {
    "#general": {
      "path": "general",
      "description": "Main coordination channel",
      "type": "root",
      "parent": null,
      "status": "active"
    }
  }
}
EOF

# Create #general channel
cat > "$ASSISTANTS_HOME/channels/general/channel.json" << EOF
{
  "name": "#general",
  "description": "Main coordination channel",
  "type": "root",
  "parent": null,
  "status": "active",
  "created": "$TIMESTAMP",
  "workdir": null,
  "docs": [],
  "lastCommit": null,
  "activeAgents": ["$AGENT_NAME"]
}
EOF

cat > "$ASSISTANTS_HOME/channels/general/context.md" << EOF
# #general — Context

Main coordination channel for quick questions, meta-work, and coordination.

---

*Channel system initialized: $TIMESTAMP*
EOF

# Create agent file
cat > "$ASSISTANTS_HOME/agents/$AGENT_NAME.json" << EOF
{
  "name": "$AGENT_NAME",
  "host": "$HOST_NAME",
  "currentChannel": "#general",
  "lastActive": "$TIMESTAMP",
  "capabilities": []
}
EOF

# Create shell profile snippet
echo ""
echo "=== Setup Complete ==="
echo ""
echo "Add this to your shell profile (~/.bashrc, ~/.zshrc, etc.):"
echo ""
echo "  export ASSISTANTS_HOME=\"$ASSISTANTS_HOME\""
echo ""
echo "Structure created at: $ASSISTANTS_HOME"
echo "Agent registered: $AGENT_NAME"
echo ""
echo "To use the channel scripts, either:"
echo "  1) Add the scripts folder to your PATH"
echo "  2) Run them with full path"
echo ""

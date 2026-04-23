#!/bin/bash
# cc-harness installer
# Installs the /harness skill into Claude Code

set -e

COMMANDS_DIR="$HOME/.claude/commands"
TARGET="$COMMANDS_DIR/harness.md"
SKILL_URL="https://raw.githubusercontent.com/Hisensen/cc-harness/main/harness.md"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  cc-harness installer"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check Claude Code is installed
if ! command -v claude &>/dev/null; then
  echo "✗ Claude Code CLI not found."
  echo "  Install it first: https://claude.ai/code"
  exit 1
fi

# Create commands directory if it doesn't exist
mkdir -p "$COMMANDS_DIR"

# Download skill file
echo "→ Downloading harness.md..."
if command -v curl &>/dev/null; then
  curl -fsSL "$SKILL_URL" -o "$TARGET"
elif command -v wget &>/dev/null; then
  wget -q "$SKILL_URL" -O "$TARGET"
else
  echo "✗ curl or wget is required."
  exit 1
fi

echo ""
echo "✓ Installed to: $TARGET"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Usage"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Open Claude Code in your project directory, then:"
echo ""
echo "    /harness requirements.md     # from a file"
echo "    /harness build a todo CLI    # inline description"
echo "    /harness                     # from conversation context"
echo ""
echo "  To add new criteria after a passing run, just run /harness again."
echo ""

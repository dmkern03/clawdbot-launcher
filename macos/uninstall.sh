#!/bin/bash

# Clawdbot Gateway Launcher - macOS Uninstallation Script

echo "============================================"
echo "  Clawdbot Gateway Launcher - Uninstaller"
echo "============================================"
echo ""

INSTALL_DIR="$HOME/.clawdbot-launcher"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_FILE="$LAUNCH_AGENTS_DIR/com.clawdbot.launcher.plist"

# Stop the gateway
echo "Stopping gateway..."
if [[ -f "$INSTALL_DIR/clawdbot-launcher.sh" ]]; then
    "$INSTALL_DIR/clawdbot-launcher.sh" stop 2>/dev/null || true
fi
pkill -f "clawdbot gateway" 2>/dev/null || true
echo "  [OK] Gateway stopped"

# Unload and remove launch agent
echo "Removing from Login Items..."
if [[ -f "$PLIST_FILE" ]]; then
    launchctl unload "$PLIST_FILE" 2>/dev/null || true
    rm -f "$PLIST_FILE"
    echo "  [OK] Removed launch agent"
else
    echo "  [SKIP] Launch agent not found"
fi

# Remove installation directory
echo "Removing installation files..."
read -p "Keep settings? (y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Keep settings.json
    find "$INSTALL_DIR" -type f ! -name "settings.json" -delete 2>/dev/null || true
    echo "  [OK] Removed files (kept settings.json)"
else
    rm -rf "$INSTALL_DIR"
    echo "  [OK] Removed installation directory"
fi

# Note about aliases
echo ""
echo "Note: Shell aliases in ~/.zshrc or ~/.bashrc were not removed."
echo "You may want to manually remove the 'Clawdbot Launcher aliases' section."
echo ""

echo "============================================"
echo "  Uninstallation Complete!"
echo "============================================"
echo ""
echo "Note: Clawdbot CLI is still installed. To remove it:"
echo "  npm uninstall -g clawdbot"
echo ""

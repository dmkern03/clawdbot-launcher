#!/bin/bash

# Clawdbot Gateway Launcher - macOS Installation Script
# Supports both Intel and Apple Silicon (M1/M2/M3/M4) Macs

set -e

echo "============================================"
echo "  Clawdbot Gateway Launcher - macOS Installer"
echo "============================================"
echo ""

# Detect architecture
ARCH=$(uname -m)
echo "Detected architecture: $ARCH"

# Check for Clawdbot CLI
echo "Checking prerequisites..."
if command -v clawdbot &> /dev/null; then
    CLAWDBOT_VERSION=$(clawdbot --version 2>&1 || echo "unknown")
    echo "  [OK] Clawdbot CLI found: $CLAWDBOT_VERSION"
else
    echo "  [WARNING] Clawdbot CLI not found."
    echo "  Please install it first: https://docs.molt.bot/start/getting-started"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for Node.js
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    echo "  [OK] Node.js found: $NODE_VERSION"
else
    echo "  [WARNING] Node.js not found. Clawdbot requires Node.js 22+."
fi

# Check for jq (used for JSON parsing in shell script)
if ! command -v jq &> /dev/null; then
    echo "  [NOTE] jq not found. Installing via Homebrew..."
    if command -v brew &> /dev/null; then
        brew install jq
    else
        echo "  [WARNING] Homebrew not found. Please install jq manually."
    fi
fi

echo ""

# Installation paths
INSTALL_DIR="$HOME/.clawdbot-launcher"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"

# Create directories
mkdir -p "$INSTALL_DIR"
mkdir -p "$LAUNCH_AGENTS_DIR"

# Copy shell script
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if [[ -f "$SCRIPT_DIR/clawdbot-launcher.sh" ]]; then
    cp "$SCRIPT_DIR/clawdbot-launcher.sh" "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/clawdbot-launcher.sh"
    echo "  [OK] Installed shell launcher"
elif [[ -f "$SCRIPT_DIR/macos/clawdbot-launcher.sh" ]]; then
    cp "$SCRIPT_DIR/macos/clawdbot-launcher.sh" "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/clawdbot-launcher.sh"
    echo "  [OK] Installed shell launcher"
else
    echo "  [ERROR] clawdbot-launcher.sh not found"
    exit 1
fi

# Copy icon if available
for icon_path in "$SCRIPT_DIR/clawdbot.ico" "$SCRIPT_DIR/assets/clawdbot-icon.png" "$SCRIPT_DIR/../clawdbot.ico" "$SCRIPT_DIR/../assets/clawdbot-icon.png"; do
    if [[ -f "$icon_path" ]]; then
        cp "$icon_path" "$INSTALL_DIR/"
        echo "  [OK] Copied icon"
        break
    fi
done

echo ""

# Create launchd plist for auto-start
read -p "Add to Login Items (start automatically)? (Y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
    PLIST_FILE="$LAUNCH_AGENTS_DIR/com.clawdbot.launcher.plist"
    
    cat > "$PLIST_FILE" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.clawdbot.launcher</string>
    <key>ProgramArguments</key>
    <array>
        <string>$INSTALL_DIR/clawdbot-launcher.sh</string>
        <string>start</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>StandardOutPath</key>
    <string>$INSTALL_DIR/launcher.log</string>
    <key>StandardErrorPath</key>
    <string>$INSTALL_DIR/launcher.log</string>
</dict>
</plist>
EOF
    
    # Load the launch agent
    launchctl unload "$PLIST_FILE" 2>/dev/null || true
    launchctl load "$PLIST_FILE"
    
    echo "  [OK] Added to Login Items"
fi

echo ""

# Create command-line aliases
read -p "Create command-line shortcuts? (Y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
    # Detect shell
    if [[ -f "$HOME/.zshrc" ]]; then
        SHELL_RC="$HOME/.zshrc"
    elif [[ -f "$HOME/.bashrc" ]]; then
        SHELL_RC="$HOME/.bashrc"
    else
        SHELL_RC="$HOME/.zshrc"
        touch "$SHELL_RC"
    fi
    
    # Add aliases if not already present
    if ! grep -q "clawdbot-launcher" "$SHELL_RC" 2>/dev/null; then
        cat >> "$SHELL_RC" << 'EOF'

# Clawdbot Launcher aliases
alias clawdbot-start="$HOME/.clawdbot-launcher/clawdbot-launcher.sh start"
alias clawdbot-stop="$HOME/.clawdbot-launcher/clawdbot-launcher.sh stop"
alias clawdbot-restart="$HOME/.clawdbot-launcher/clawdbot-launcher.sh restart"
alias clawdbot-dashboard="$HOME/.clawdbot-launcher/clawdbot-launcher.sh dashboard"
alias clawdbot-status="$HOME/.clawdbot-launcher/clawdbot-launcher.sh status"
alias clawdbot-logs="$HOME/.clawdbot-launcher/clawdbot-launcher.sh logs"
EOF
        echo "  [OK] Added aliases to $SHELL_RC"
        echo "  Run 'source $SHELL_RC' to activate"
    else
        echo "  [SKIP] Aliases already exist in $SHELL_RC"
    fi
fi

echo ""
echo "============================================"
echo "  Installation Complete!"
echo "============================================"
echo ""
echo "Usage:"
echo "  clawdbot-start      Start the gateway"
echo "  clawdbot-stop       Stop the gateway"
echo "  clawdbot-restart    Restart the gateway"
echo "  clawdbot-dashboard  Open the Control UI"
echo "  clawdbot-status     Check gateway status"
echo "  clawdbot-logs       View live logs"
echo ""
echo "The gateway will start automatically on login."
echo ""
echo "Documentation: https://docs.molt.bot/"
echo ""

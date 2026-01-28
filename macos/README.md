# Clawdbot Gateway Launcher - macOS

A background service and menu bar utility for managing the Clawdbot Gateway on macOS.

## Features

- **Auto-Start on Login** - Gateway starts automatically when you log in
- **Auto-Restart** - Automatically restarts if the gateway crashes
- **Background Operation** - Runs silently in the background
- **Native Notifications** - Get notified of status changes
- **Command-Line Tools** - Easy CLI commands for management

## Requirements

- macOS 11 (Big Sur) or later
- Apple Silicon (M1/M2/M3/M4) or Intel Mac
- [Node.js](https://nodejs.org/) 22 or later
- [Clawdbot CLI](https://docs.molt.bot/start/getting-started) installed
- [jq](https://stedolan.github.io/jq/) for JSON parsing (installed automatically via Homebrew)

## Installation

### Quick Install

```bash
cd macos
chmod +x install.sh
./install.sh
```

The installer will:
1. Copy the launcher script to `~/.clawdbot-launcher/`
2. Create a launchd agent for auto-start
3. Add shell aliases for easy management

### Manual Install

1. Copy `clawdbot-launcher.sh` to `~/.clawdbot-launcher/`
2. Make it executable: `chmod +x ~/.clawdbot-launcher/clawdbot-launcher.sh`
3. Create the launchd plist (see install.sh for template)

## Usage

### Shell Commands

After installation, these aliases are available:

| Command | Description |
|---------|-------------|
| `clawdbot-start` | Start the gateway with auto-restart monitor |
| `clawdbot-stop` | Stop the gateway |
| `clawdbot-restart` | Restart the gateway |
| `clawdbot-dashboard` | Open the Control UI in your browser |
| `clawdbot-status` | Check if gateway is running |
| `clawdbot-logs` | View live logs |

### Direct Script Usage

```bash
~/.clawdbot-launcher/clawdbot-launcher.sh <command>

Commands:
  start       Start the gateway and monitor
  stop        Stop the gateway
  restart     Restart the gateway
  status      Check if gateway is running
  health      Run health check
  dashboard   Open the Control UI in browser
  docs        Open documentation in browser
  logs        View logs (tail -f)
  monitor     Run the auto-restart monitor (foreground)
```

## Configuration

Settings are stored in `~/.clawdbot-launcher/settings.json`:

```json
{
    "DashboardUrl": "http://127.0.0.1:18789/",
    "AutoRestartEnabled": true,
    "AutoRestartIntervalSeconds": 5
}
```

## Logs

Logs are stored at `~/.clawdbot-launcher/launcher.log`

View live logs:
```bash
clawdbot-logs
# or
tail -f ~/.clawdbot-launcher/launcher.log
```

## Uninstallation

```bash
cd macos
chmod +x uninstall.sh
./uninstall.sh
```

Or manually:
1. Stop the gateway: `clawdbot-stop`
2. Unload the launch agent: `launchctl unload ~/Library/LaunchAgents/com.clawdbot.launcher.plist`
3. Remove files: `rm -rf ~/.clawdbot-launcher`
4. Remove the plist: `rm ~/Library/LaunchAgents/com.clawdbot.launcher.plist`
5. Remove aliases from `~/.zshrc` or `~/.bashrc`

## Native App (Optional)

For a native menu bar app experience, the `ClawdbotLauncher/` directory contains a SwiftUI app that can be built with Xcode. This provides:

- Menu bar icon
- Visual status indicator
- Native macOS notifications
- Settings dialogs

To build:
1. Open `ClawdbotLauncher/` in Xcode
2. Build and run
3. Copy to Applications folder

## Troubleshooting

### Gateway won't start
- Ensure Clawdbot CLI is installed: `clawdbot --version`
- Check Node.js version: `node --version` (requires 22+)
- Run `clawdbot doctor` to diagnose issues

### Auto-start not working
- Check if launchd agent is loaded: `launchctl list | grep clawdbot`
- Reload: `launchctl load ~/Library/LaunchAgents/com.clawdbot.launcher.plist`

### Permission issues
- Ensure scripts are executable: `chmod +x ~/.clawdbot-launcher/*.sh`

## Links

- [Clawdbot Documentation](https://docs.molt.bot/)
- [Clawdbot GitHub](https://github.com/clawdbot/clawdbot)

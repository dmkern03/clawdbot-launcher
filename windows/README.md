# Clawdbot Gateway Launcher - Windows

A system tray application for managing the Clawdbot Gateway on Windows.

## Features

- **System Tray Icon** - Runs in the notification area with the Clawdbot icon
- **Auto-Restart** - Automatically restarts if the gateway crashes
- **Background Operation** - Gateway runs hidden, show/hide on demand
- **Quick Access Menu** - Right-click for instant access to all features
- **Persistent Settings** - Your preferences are saved between sessions
- **Windows Startup** - Optionally start with Windows

## Requirements

- Windows 10/11
- [Node.js](https://nodejs.org/) 22 or later
- [Clawdbot CLI](https://docs.molt.bot/start/getting-started) installed and configured
- PowerShell 5.1 or later (included with Windows)

## Installation

### Quick Install

1. Download or clone this repository
2. Run PowerShell as Administrator
3. Execute the installer:
   ```powershell
   powershell -ExecutionPolicy Bypass -File install.ps1
   ```

### Manual Install

1. Copy the `windows` folder contents to `C:\Users\YourName\ClawdbotLauncher`
2. Place your icon file as `clawdbot.ico` in that folder
3. Create shortcuts manually or run `install.ps1`

## Usage

### Starting the Application

Double-click the **Clawdbot Gateway** shortcut on your desktop, or let it start automatically with Windows.

### System Tray Menu

Right-click the tray icon for the full menu:

| Menu Item | Description |
|-----------|-------------|
| **Show Window** | Display the gateway terminal window |
| **Hide Window** | Hide the terminal to background |
| **Open Dashboard** | Open the Control UI in your browser |
| **Health Check** | Run health check, show balloon notification |
| **Status** | Open terminal with full diagnostic status |
| **View Logs** | Open terminal with live log streaming |
| **Restart Gateway** | Stop and restart the gateway |
| **Stop Gateway** | Stop the gateway |
| **Settings** | Configuration submenu |
| **Exit** | Stop the gateway and close the tray app |

### Settings Submenu

| Setting | Description |
|---------|-------------|
| **Dashboard URL...** | Configure the Control UI URL |
| **Auto-Restart Enabled** | Toggle automatic restart on crash |
| **Show Notifications** | Toggle balloon notifications |
| **Documentation** | Open Clawdbot docs in browser |
| **About** | Show application information |

### Quick Actions

- **Double-click tray icon** - Show the gateway window

## Configuration

Settings are stored in `settings.json` in the installation directory:

```json
{
  "DashboardUrl": "http://127.0.0.1:18789/",
  "AutoRestartEnabled": true,
  "AutoRestartIntervalSeconds": 5,
  "ShowBalloonNotifications": true
}
```

## File Structure

```
ClawdbotLauncher/
├── clawdbot-tray.ps1      # Main PowerShell application
├── clawdbot-tray.vbs      # VBS wrapper for hidden launch
├── clawdbot.ico           # Tray icon
├── install.ps1            # Installation script
├── uninstall.ps1          # Uninstallation script
├── settings.json          # User settings (created on first run)
└── README.md              # This file
```

## Troubleshooting

### Gateway won't start
- Ensure Clawdbot CLI is installed: `clawdbot --version`
- Check Node.js version: `node --version` (requires 22+)
- Run `clawdbot doctor` to diagnose issues

### Icon not showing in tray
- Ensure `clawdbot.ico` exists in the installation directory
- Try restarting the application

### Auto-restart not working
- Check that "Auto-Restart Enabled" is checked in Settings
- View logs to see if there are startup errors

### Dashboard won't open
- Verify the gateway is running (check for the terminal window)
- Confirm the Dashboard URL in Settings matches your configuration

### Terminal opens before tray app
- Check Task Manager > Startup tab for duplicate entries
- Remove any old startup items (see Cleanup section)

## Cleanup Old Startup Items

If you have duplicate startup items, check these locations:

1. **Startup Folder**: `Win+R` > `shell:startup`
   - Remove any old `run-clawdbot.vbs` or duplicate entries

2. **Task Scheduler**: `Win+R` > `taskschd.msc`
   - Look for any "Clawdbot" or "Moltbot" tasks
   - Delete if not needed

3. **Registry** (advanced):
   - `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`

## Uninstallation

Run `uninstall.ps1` or manually:

1. Exit the tray application
2. Remove the shortcut from Desktop
3. Remove the shortcut from Startup folder
4. Delete the installation directory

## Links

- [Clawdbot Documentation](https://docs.molt.bot/)
- [Clawdbot GitHub](https://github.com/clawdbot/clawdbot)

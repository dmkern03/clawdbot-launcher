# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-28

### Added

#### Windows
- System tray application with Clawdbot icon
- Auto-restart functionality when gateway crashes
- Background operation (hidden terminal window)
- Right-click context menu with:
  - Show/Hide window controls
  - Open Dashboard (Control UI)
  - Health Check with balloon notifications
  - Status diagnostics
  - Live log viewer
  - Restart Gateway
  - Stop Gateway
- Settings submenu with:
  - Configurable Dashboard URL
  - Toggle auto-restart
  - Toggle balloon notifications
  - Link to documentation
  - About dialog
- Persistent settings saved to JSON
- Windows Startup integration
- Installation and uninstallation scripts

#### macOS
- Background service with launchd integration
- Shell script launcher with commands:
  - start, stop, restart
  - status, health
  - dashboard, docs, logs
- Auto-restart monitoring
- Native macOS notifications
- Shell aliases for easy management
- Login Items integration
- Installation and uninstallation scripts
- SwiftUI menu bar app (source code for optional native app)

### Technical Details
- Windows: PowerShell with Windows Forms for system tray
- macOS: Bash script with launchd for service management
- Both platforms: JSON settings persistence
- Auto-restart interval: 5 seconds (configurable)
- Default dashboard URL: http://127.0.0.1:18789/

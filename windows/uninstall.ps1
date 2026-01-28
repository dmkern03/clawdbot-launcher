# Clawdbot Gateway Launcher - Windows Uninstallation Script

param(
    [string]$InstallPath = "$env:USERPROFILE\ClawdbotLauncher",
    [switch]$KeepSettings
)

$ErrorActionPreference = "SilentlyContinue"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Clawdbot Gateway Launcher - Uninstaller" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Stop any running instances
Write-Host "Stopping running instances..." -ForegroundColor Yellow
Get-Process | Where-Object { $_.MainWindowTitle -like "*clawdbot*" -or $_.ProcessName -like "*clawdbot*" } | Stop-Process -Force 2>$null
Get-Process powershell | Where-Object { $_.MainModule.FileName -and (Get-Content $_.MainModule.FileName -ErrorAction SilentlyContinue) -like "*clawdbot-tray*" } | Stop-Process -Force 2>$null
Write-Host "  [OK] Stopped running processes" -ForegroundColor Green

# Remove desktop shortcut
Write-Host "Removing shortcuts..." -ForegroundColor Yellow
$desktopPath = [Environment]::GetFolderPath('Desktop')
$desktopShortcut = Join-Path $desktopPath "Clawdbot Gateway.lnk"
if (Test-Path $desktopShortcut) {
    Remove-Item $desktopShortcut -Force
    Write-Host "  [OK] Removed desktop shortcut" -ForegroundColor Green
} else {
    Write-Host "  [SKIP] Desktop shortcut not found" -ForegroundColor Yellow
}

# Remove startup shortcut
$startupPath = [Environment]::GetFolderPath('Startup')
$startupShortcut = Join-Path $startupPath "Clawdbot Gateway.lnk"
if (Test-Path $startupShortcut) {
    Remove-Item $startupShortcut -Force
    Write-Host "  [OK] Removed startup shortcut" -ForegroundColor Green
} else {
    Write-Host "  [SKIP] Startup shortcut not found" -ForegroundColor Yellow
}

# Also check for old VBS in startup
$startupVbs = Join-Path $startupPath "Clawdbot Gateway.vbs"
if (Test-Path $startupVbs) {
    Remove-Item $startupVbs -Force
    Write-Host "  [OK] Removed old startup VBS" -ForegroundColor Green
}

# Remove old run-clawdbot.vbs if it exists
$oldStartupVbs = Join-Path $startupPath "run-clawdbot.vbs"
if (Test-Path $oldStartupVbs) {
    Remove-Item $oldStartupVbs -Force
    Write-Host "  [OK] Removed legacy startup VBS (run-clawdbot.vbs)" -ForegroundColor Green
}

# Remove installation directory
Write-Host "Removing installation files..." -ForegroundColor Yellow
if (Test-Path $InstallPath) {
    if ($KeepSettings) {
        # Keep settings.json, remove everything else
        Get-ChildItem $InstallPath -Exclude "settings.json" | Remove-Item -Recurse -Force
        Write-Host "  [OK] Removed files (kept settings.json)" -ForegroundColor Green
    } else {
        Remove-Item $InstallPath -Recurse -Force
        Write-Host "  [OK] Removed installation directory" -ForegroundColor Green
    }
} else {
    Write-Host "  [SKIP] Installation directory not found" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Uninstallation Complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Note: Clawdbot CLI is still installed. To remove it:" -ForegroundColor Yellow
Write-Host "  npm uninstall -g clawdbot" -ForegroundColor White
Write-Host ""

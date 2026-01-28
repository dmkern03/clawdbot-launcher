# Clawdbot Gateway Launcher - Windows Installation Script
# Run as Administrator for best results

param(
    [switch]$AddToStartup,
    [switch]$CreateDesktopShortcut,
    [string]$InstallPath = "$env:USERPROFILE\ClawdbotLauncher"
)

$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Clawdbot Gateway Launcher - Installer" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check for Clawdbot CLI
Write-Host "Checking prerequisites..." -ForegroundColor Yellow
try {
    $clawdbotVersion = & clawdbot --version 2>&1
    Write-Host "  [OK] Clawdbot CLI found: $clawdbotVersion" -ForegroundColor Green
} catch {
    Write-Host "  [WARNING] Clawdbot CLI not found. Please install it first." -ForegroundColor Red
    Write-Host "  Visit: https://docs.molt.bot/start/getting-started" -ForegroundColor Yellow
    $continue = Read-Host "Continue anyway? (y/n)"
    if ($continue -ne "y") { exit 1 }
}

# Check for Node.js
try {
    $nodeVersion = & node --version 2>&1
    Write-Host "  [OK] Node.js found: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "  [WARNING] Node.js not found. Clawdbot requires Node.js 22+." -ForegroundColor Red
}

Write-Host ""

# Create installation directory
Write-Host "Installing to: $InstallPath" -ForegroundColor Yellow
if (!(Test-Path $InstallPath)) {
    New-Item -ItemType Directory -Path $InstallPath -Force | Out-Null
    Write-Host "  [OK] Created installation directory" -ForegroundColor Green
} else {
    Write-Host "  [OK] Installation directory exists" -ForegroundColor Green
}

# Copy files
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$filesToCopy = @("clawdbot-tray.ps1", "clawdbot-tray.vbs", "clawdbot.ico")

foreach ($file in $filesToCopy) {
    $sourcePath = Join-Path $scriptPath $file
    if (Test-Path $sourcePath) {
        Copy-Item $sourcePath -Destination $InstallPath -Force
        Write-Host "  [OK] Copied $file" -ForegroundColor Green
    } else {
        # Try windows subdirectory
        $sourcePath = Join-Path $scriptPath "windows\$file"
        if (Test-Path $sourcePath) {
            Copy-Item $sourcePath -Destination $InstallPath -Force
            Write-Host "  [OK] Copied $file" -ForegroundColor Green
        } else {
            Write-Host "  [SKIP] $file not found in source" -ForegroundColor Yellow
        }
    }
}

# Check if icon exists, if not provide instructions
$iconPath = Join-Path $InstallPath "clawdbot.ico"
if (!(Test-Path $iconPath)) {
    Write-Host ""
    Write-Host "  [NOTE] Icon file not found. Please add clawdbot.ico to:" -ForegroundColor Yellow
    Write-Host "         $InstallPath" -ForegroundColor Yellow
}

Write-Host ""

# Ask about shortcuts if not specified
if (!$PSBoundParameters.ContainsKey('CreateDesktopShortcut')) {
    $response = Read-Host "Create desktop shortcut? (Y/n)"
    $CreateDesktopShortcut = ($response -eq "" -or $response -eq "y" -or $response -eq "Y")
}

if (!$PSBoundParameters.ContainsKey('AddToStartup')) {
    $response = Read-Host "Add to Windows startup? (Y/n)"
    $AddToStartup = ($response -eq "" -or $response -eq "y" -or $response -eq "Y")
}

# Create shortcuts
$WshShell = New-Object -ComObject WScript.Shell

if ($CreateDesktopShortcut) {
    $desktopPath = [Environment]::GetFolderPath('Desktop')
    $shortcutPath = Join-Path $desktopPath "Clawdbot Gateway.lnk"
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = "wscript.exe"
    $shortcut.Arguments = "`"$InstallPath\clawdbot-tray.vbs`""
    $shortcut.WorkingDirectory = $InstallPath
    if (Test-Path $iconPath) {
        $shortcut.IconLocation = "$iconPath,0"
    }
    $shortcut.Description = "Launch Clawdbot Gateway Tray App"
    $shortcut.Save()
    Write-Host "  [OK] Created desktop shortcut" -ForegroundColor Green
}

if ($AddToStartup) {
    $startupPath = [Environment]::GetFolderPath('Startup')
    $shortcutPath = Join-Path $startupPath "Clawdbot Gateway.lnk"
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = "wscript.exe"
    $shortcut.Arguments = "`"$InstallPath\clawdbot-tray.vbs`""
    $shortcut.WorkingDirectory = $InstallPath
    if (Test-Path $iconPath) {
        $shortcut.IconLocation = "$iconPath,0"
    }
    $shortcut.Description = "Launch Clawdbot Gateway Tray App"
    $shortcut.Save()
    Write-Host "  [OK] Added to Windows startup" -ForegroundColor Green
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Installation Complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To start the application:" -ForegroundColor Yellow
Write-Host "  - Double-click 'Clawdbot Gateway' on your desktop" -ForegroundColor White
Write-Host "  - Or restart Windows to auto-start" -ForegroundColor White
Write-Host ""
Write-Host "Documentation: https://docs.molt.bot/" -ForegroundColor Cyan
Write-Host ""

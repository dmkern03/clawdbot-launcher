Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Settings file path
$settingsFile = "$env:USERPROFILE\ClawdbotLauncher\settings.json"

# Default settings
$defaultSettings = @{
    DashboardUrl = "http://127.0.0.1:18789/"
    AutoRestartEnabled = $true
    AutoRestartIntervalSeconds = 5
    ShowBalloonNotifications = $true
}

# Load or create settings
function Load-Settings {
    if (Test-Path $settingsFile) {
        try {
            $loaded = Get-Content $settingsFile | ConvertFrom-Json
            $settings = @{}
            foreach ($key in $defaultSettings.Keys) {
                if ($null -ne $loaded.$key) {
                    $settings[$key] = $loaded.$key
                } else {
                    $settings[$key] = $defaultSettings[$key]
                }
            }
            return $settings
        } catch {
            return $defaultSettings.Clone()
        }
    }
    return $defaultSettings.Clone()
}

function Save-Settings {
    param($settings)
    $settings | ConvertTo-Json | Set-Content $settingsFile
}

$global:settings = Load-Settings

# Create the NotifyIcon (system tray icon)
$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = New-Object System.Drawing.Icon("$env:USERPROFILE\ClawdbotLauncher\clawdbot.ico")
$notifyIcon.Text = "Clawdbot Gateway"
$notifyIcon.Visible = $true

# Create context menu
$contextMenu = New-Object System.Windows.Forms.ContextMenuStrip

$showItem = New-Object System.Windows.Forms.ToolStripMenuItem
$showItem.Text = "Show Window"

$hideItem = New-Object System.Windows.Forms.ToolStripMenuItem
$hideItem.Text = "Hide Window"

$separator1 = New-Object System.Windows.Forms.ToolStripSeparator

$dashboardItem = New-Object System.Windows.Forms.ToolStripMenuItem
$dashboardItem.Text = "Open Dashboard"

$healthItem = New-Object System.Windows.Forms.ToolStripMenuItem
$healthItem.Text = "Health Check"

$statusItem = New-Object System.Windows.Forms.ToolStripMenuItem
$statusItem.Text = "Status"

$logsItem = New-Object System.Windows.Forms.ToolStripMenuItem
$logsItem.Text = "View Logs"

$separator2 = New-Object System.Windows.Forms.ToolStripSeparator

$restartItem = New-Object System.Windows.Forms.ToolStripMenuItem
$restartItem.Text = "Restart Gateway"

$stopItem = New-Object System.Windows.Forms.ToolStripMenuItem
$stopItem.Text = "Stop Gateway"

$separator3 = New-Object System.Windows.Forms.ToolStripSeparator

# Settings submenu
$settingsMenu = New-Object System.Windows.Forms.ToolStripMenuItem
$settingsMenu.Text = "Settings"

$dashboardUrlItem = New-Object System.Windows.Forms.ToolStripMenuItem
$dashboardUrlItem.Text = "Dashboard URL..."

$autoRestartItem = New-Object System.Windows.Forms.ToolStripMenuItem
$autoRestartItem.Text = "Auto-Restart Enabled"
$autoRestartItem.CheckOnClick = $true
$autoRestartItem.Checked = $global:settings.AutoRestartEnabled

$balloonItem = New-Object System.Windows.Forms.ToolStripMenuItem
$balloonItem.Text = "Show Notifications"
$balloonItem.CheckOnClick = $true
$balloonItem.Checked = $global:settings.ShowBalloonNotifications

$settingsSeparator = New-Object System.Windows.Forms.ToolStripSeparator

$docsItem = New-Object System.Windows.Forms.ToolStripMenuItem
$docsItem.Text = "Documentation"

$aboutItem = New-Object System.Windows.Forms.ToolStripMenuItem
$aboutItem.Text = "About"

$settingsMenu.DropDownItems.Add($dashboardUrlItem)
$settingsMenu.DropDownItems.Add($autoRestartItem)
$settingsMenu.DropDownItems.Add($balloonItem)
$settingsMenu.DropDownItems.Add($settingsSeparator)
$settingsMenu.DropDownItems.Add($docsItem)
$settingsMenu.DropDownItems.Add($aboutItem)

$separator4 = New-Object System.Windows.Forms.ToolStripSeparator

$exitItem = New-Object System.Windows.Forms.ToolStripMenuItem
$exitItem.Text = "Exit"

$contextMenu.Items.Add($showItem)
$contextMenu.Items.Add($hideItem)
$contextMenu.Items.Add($separator1)
$contextMenu.Items.Add($dashboardItem)
$contextMenu.Items.Add($healthItem)
$contextMenu.Items.Add($statusItem)
$contextMenu.Items.Add($logsItem)
$contextMenu.Items.Add($separator2)
$contextMenu.Items.Add($restartItem)
$contextMenu.Items.Add($stopItem)
$contextMenu.Items.Add($separator3)
$contextMenu.Items.Add($settingsMenu)
$contextMenu.Items.Add($separator4)
$contextMenu.Items.Add($exitItem)

$notifyIcon.ContextMenuStrip = $contextMenu

# Global variables
$global:clawdbotProcess = $null
$global:autoRestart = $global:settings.AutoRestartEnabled
$global:windowVisible = $false

# Win32 API for showing/hiding windows
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
}
"@

# Helper function for balloon notifications
function Show-Balloon {
    param($title, $message, $icon = [System.Windows.Forms.ToolTipIcon]::Info)
    if ($global:settings.ShowBalloonNotifications) {
        $notifyIcon.ShowBalloonTip(2000, $title, $message, $icon)
    }
}

# Function to start clawdbot (starts hidden by default)
function Start-Clawdbot {
    param([bool]$startHidden = $true)
    
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "cmd.exe"
    $psi.Arguments = "/k clawdbot gateway --verbose"
    $psi.UseShellExecute = $true
    if ($startHidden) {
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    }
    $global:clawdbotProcess = [System.Diagnostics.Process]::Start($psi)
    $global:windowVisible = -not $startHidden
    Start-Sleep -Milliseconds 500
}

# Show window function
function Show-ClawdbotWindow {
    if ($global:clawdbotProcess -and !$global:clawdbotProcess.HasExited) {
        [Win32]::ShowWindow($global:clawdbotProcess.MainWindowHandle, 9) # SW_RESTORE
        [Win32]::SetForegroundWindow($global:clawdbotProcess.MainWindowHandle)
        $global:windowVisible = $true
    }
}

# Hide window function
function Hide-ClawdbotWindow {
    if ($global:clawdbotProcess -and !$global:clawdbotProcess.HasExited) {
        [Win32]::ShowWindow($global:clawdbotProcess.MainWindowHandle, 0) # SW_HIDE
        $global:windowVisible = $false
    }
}

# Stop gateway function (runs clawdbot gateway stop)
function Stop-Gateway {
    $global:autoRestart = $false
    $autoRestartItem.Checked = $false
    Start-Process -FilePath "clawdbot" -ArgumentList "gateway", "stop" -NoNewWindow -Wait
    Start-Sleep -Milliseconds 500
}

# Event handlers
$showItem.Add_Click({ Show-ClawdbotWindow })
$hideItem.Add_Click({ Hide-ClawdbotWindow })

# Open Dashboard in browser
$dashboardItem.Add_Click({
    Start-Process $global:settings.DashboardUrl
})

# Health Check
$healthItem.Add_Click({
    $result = & clawdbot health 2>&1
    $status = if ($LASTEXITCODE -eq 0) { "Healthy" } else { "Issues Detected" }
    $resultText = ($result | Out-String)
    $displayText = $resultText.Substring(0, [Math]::Min(200, $resultText.Length))
    $notifyIcon.ShowBalloonTip(5000, "Clawdbot Health: $status", $displayText, [System.Windows.Forms.ToolTipIcon]::Info)
})

# Status Check
$statusItem.Add_Click({
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "cmd.exe"
    $psi.Arguments = "/k clawdbot status --all"
    $psi.UseShellExecute = $true
    [System.Diagnostics.Process]::Start($psi)
})

# View Logs
$logsItem.Add_Click({
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "cmd.exe"
    $psi.Arguments = "/k clawdbot logs --follow"
    $psi.UseShellExecute = $true
    [System.Diagnostics.Process]::Start($psi)
})

$restartItem.Add_Click({
    $wasAutoRestart = $global:autoRestart
    $global:autoRestart = $false
    if ($global:clawdbotProcess -and !$global:clawdbotProcess.HasExited) {
        $global:clawdbotProcess.Kill()
    }
    Start-Sleep -Milliseconds 500
    $global:autoRestart = $wasAutoRestart
    Start-Clawdbot -startHidden $false
    Show-Balloon "Clawdbot Gateway" "Gateway restarted"
})

$stopItem.Add_Click({
    Stop-Gateway
    Show-Balloon "Clawdbot Gateway" "Gateway stopped"
})

# Settings handlers
$dashboardUrlItem.Add_Click({
    $inputForm = New-Object System.Windows.Forms.Form
    $inputForm.Text = "Dashboard URL"
    $inputForm.Size = New-Object System.Drawing.Size(450, 150)
    $inputForm.StartPosition = "CenterScreen"
    $inputForm.FormBorderStyle = "FixedDialog"
    $inputForm.MaximizeBox = $false
    $inputForm.MinimizeBox = $false

    $label = New-Object System.Windows.Forms.Label
    $label.Text = "Enter the Clawdbot Dashboard URL:"
    $label.Location = New-Object System.Drawing.Point(10, 15)
    $label.Size = New-Object System.Drawing.Size(400, 20)

    $textBox = New-Object System.Windows.Forms.TextBox
    $textBox.Location = New-Object System.Drawing.Point(10, 40)
    $textBox.Size = New-Object System.Drawing.Size(410, 20)
    $textBox.Text = $global:settings.DashboardUrl

    $okButton = New-Object System.Windows.Forms.Button
    $okButton.Text = "OK"
    $okButton.Location = New-Object System.Drawing.Point(260, 75)
    $okButton.DialogResult = [System.Windows.Forms.DialogResult]::OK

    $cancelButton = New-Object System.Windows.Forms.Button
    $cancelButton.Text = "Cancel"
    $cancelButton.Location = New-Object System.Drawing.Point(345, 75)
    $cancelButton.DialogResult = [System.Windows.Forms.DialogResult]::Cancel

    $inputForm.Controls.Add($label)
    $inputForm.Controls.Add($textBox)
    $inputForm.Controls.Add($okButton)
    $inputForm.Controls.Add($cancelButton)
    $inputForm.AcceptButton = $okButton
    $inputForm.CancelButton = $cancelButton

    if ($inputForm.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $global:settings.DashboardUrl = $textBox.Text
        Save-Settings $global:settings
        Show-Balloon "Settings Saved" "Dashboard URL updated"
    }
})

$autoRestartItem.Add_Click({
    $global:settings.AutoRestartEnabled = $autoRestartItem.Checked
    $global:autoRestart = $autoRestartItem.Checked
    Save-Settings $global:settings
})

$balloonItem.Add_Click({
    $global:settings.ShowBalloonNotifications = $balloonItem.Checked
    Save-Settings $global:settings
})

$docsItem.Add_Click({
    Start-Process "https://docs.molt.bot/"
})

$aboutItem.Add_Click({
    [System.Windows.Forms.MessageBox]::Show(
        "Clawdbot Gateway Launcher`n`nA system tray utility for managing the Clawdbot Gateway.`n`nFeatures:`n- Auto-restart on crash`n- Quick access to Dashboard, Logs, and Status`n- Background operation`n`nDocumentation: https://docs.molt.bot/",
        "About Clawdbot Launcher",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    )
})

$exitItem.Add_Click({
    $global:autoRestart = $false
    if ($global:clawdbotProcess -and !$global:clawdbotProcess.HasExited) {
        $global:clawdbotProcess.Kill()
    }
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

# Double-click on tray icon toggles window
$notifyIcon.Add_DoubleClick({
    if ($global:clawdbotProcess -and !$global:clawdbotProcess.HasExited) {
        Show-ClawdbotWindow
    }
})

# Timer to check if process is still running and auto-restart (silently in background)
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $global:settings.AutoRestartIntervalSeconds * 1000
$timer.Add_Tick({
    if ($global:autoRestart -and ($null -eq $global:clawdbotProcess -or $global:clawdbotProcess.HasExited)) {
        Start-Clawdbot -startHidden $true
        Show-Balloon "Clawdbot Gateway" "Gateway auto-restarted"
    }
})
$timer.Start()

# Start clawdbot initially (hidden)
Start-Clawdbot -startHidden $true

# Run the application
[System.Windows.Forms.Application]::Run()

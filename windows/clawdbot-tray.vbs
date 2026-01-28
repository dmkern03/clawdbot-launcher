Set WshShell = CreateObject("WScript.Shell")
strPath = WshShell.ExpandEnvironmentStrings("%USERPROFILE%")
WshShell.Run "powershell -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & strPath & "\ClawdbotLauncher\clawdbot-tray.ps1""", 0, False

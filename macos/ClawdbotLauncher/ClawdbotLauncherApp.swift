import SwiftUI
import AppKit
import UserNotifications

@main
struct ClawdbotLauncherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var gatewayProcess: Process?
    var monitorTimer: Timer?
    var settings = LauncherSettings.load()
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)
        
        // Request notification permissions
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        
        // Setup menu bar
        setupMenuBar()
        
        // Start gateway
        startGateway()
        
        // Start monitor
        startMonitor()
    }
    
    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            if let iconPath = Bundle.main.path(forResource: "clawdbot", ofType: "png"),
               let icon = NSImage(contentsOfFile: iconPath) {
                icon.size = NSSize(width: 18, height: 18)
                button.image = icon
            } else {
                button.title = "🦀"
            }
        }
        
        updateMenu()
    }
    
    func updateMenu() {
        let menu = NSMenu()
        
        // Status
        let statusItem = NSMenuItem(title: isGatewayRunning() ? "● Gateway Running" : "○ Gateway Stopped", action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Open Dashboard
        menu.addItem(NSMenuItem(title: "Open Dashboard", action: #selector(openDashboard), keyEquivalent: "d"))
        
        // Health Check
        menu.addItem(NSMenuItem(title: "Health Check", action: #selector(healthCheck), keyEquivalent: "h"))
        
        // Status
        menu.addItem(NSMenuItem(title: "View Status", action: #selector(viewStatus), keyEquivalent: "s"))
        
        // View Logs
        menu.addItem(NSMenuItem(title: "View Logs", action: #selector(viewLogs), keyEquivalent: "l"))
        
        menu.addItem(NSMenuItem.separator())
        
        // Restart Gateway
        menu.addItem(NSMenuItem(title: "Restart Gateway", action: #selector(restartGateway), keyEquivalent: "r"))
        
        // Stop Gateway
        menu.addItem(NSMenuItem(title: "Stop Gateway", action: #selector(stopGateway), keyEquivalent: ""))
        
        menu.addItem(NSMenuItem.separator())
        
        // Settings submenu
        let settingsMenu = NSMenu()
        
        let dashboardUrlItem = NSMenuItem(title: "Dashboard URL...", action: #selector(configureDashboardUrl), keyEquivalent: "")
        settingsMenu.addItem(dashboardUrlItem)
        
        let autoRestartItem = NSMenuItem(title: "Auto-Restart Enabled", action: #selector(toggleAutoRestart), keyEquivalent: "")
        autoRestartItem.state = settings.autoRestartEnabled ? .on : .off
        settingsMenu.addItem(autoRestartItem)
        
        let notificationsItem = NSMenuItem(title: "Show Notifications", action: #selector(toggleNotifications), keyEquivalent: "")
        notificationsItem.state = settings.showNotifications ? .on : .off
        settingsMenu.addItem(notificationsItem)
        
        settingsMenu.addItem(NSMenuItem.separator())
        
        settingsMenu.addItem(NSMenuItem(title: "Documentation", action: #selector(openDocs), keyEquivalent: ""))
        settingsMenu.addItem(NSMenuItem(title: "About", action: #selector(showAbout), keyEquivalent: ""))
        
        let settingsMenuItem = NSMenuItem(title: "Settings", action: nil, keyEquivalent: "")
        settingsMenuItem.submenu = settingsMenu
        menu.addItem(settingsMenuItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))
        
        statusItem?.menu = menu
    }
    
    // MARK: - Gateway Management
    
    func startGateway() {
        guard !isGatewayRunning() else { return }
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["clawdbot", "gateway", "--verbose"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        
        do {
            try process.run()
            gatewayProcess = process
            log("Gateway started with PID \(process.processIdentifier)")
            updateMenu()
        } catch {
            log("Failed to start gateway: \(error)")
            showNotification(title: "Clawdbot Gateway", body: "Failed to start gateway: \(error.localizedDescription)")
        }
    }
    
    @objc func stopGateway() {
        log("Stopping gateway...")
        
        // Run clawdbot gateway stop
        let stopProcess = Process()
        stopProcess.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        stopProcess.arguments = ["clawdbot", "gateway", "stop"]
        try? stopProcess.run()
        stopProcess.waitUntilExit()
        
        // Terminate our process if still running
        gatewayProcess?.terminate()
        gatewayProcess = nil
        
        // Kill any remaining processes
        let killProcess = Process()
        killProcess.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        killProcess.arguments = ["-f", "clawdbot gateway"]
        try? killProcess.run()
        
        log("Gateway stopped")
        updateMenu()
    }
    
    @objc func restartGateway() {
        stopGateway()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.startGateway()
            self?.showNotification(title: "Clawdbot Gateway", body: "Gateway restarted")
        }
    }
    
    func isGatewayRunning() -> Bool {
        if let process = gatewayProcess, process.isRunning {
            return true
        }
        
        // Check for any clawdbot gateway process
        let checkProcess = Process()
        checkProcess.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        checkProcess.arguments = ["-f", "clawdbot gateway"]
        checkProcess.standardOutput = FileHandle.nullDevice
        checkProcess.standardError = FileHandle.nullDevice
        
        try? checkProcess.run()
        checkProcess.waitUntilExit()
        
        return checkProcess.terminationStatus == 0
    }
    
    // MARK: - Monitor
    
    func startMonitor() {
        monitorTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(settings.autoRestartIntervalSeconds), repeats: true) { [weak self] _ in
            self?.checkGateway()
        }
    }
    
    func checkGateway() {
        updateMenu()
        
        guard settings.autoRestartEnabled else { return }
        
        if !isGatewayRunning() {
            log("Gateway not running, auto-restarting...")
            startGateway()
            showNotification(title: "Clawdbot Gateway", body: "Gateway auto-restarted")
        }
    }
    
    // MARK: - Menu Actions
    
    @objc func openDashboard() {
        if let url = URL(string: settings.dashboardUrl) {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc func healthCheck() {
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["clawdbot", "health"]
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "No output"
            
            showNotification(title: "Clawdbot Health Check", body: output.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch {
            showNotification(title: "Health Check Failed", body: error.localizedDescription)
        }
    }
    
    @objc func viewStatus() {
        runInTerminal("clawdbot status --all")
    }
    
    @objc func viewLogs() {
        runInTerminal("clawdbot logs --follow")
    }
    
    func runInTerminal(_ command: String) {
        let script = """
        tell application "Terminal"
            activate
            do script "\(command)"
        end tell
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)
        }
    }
    
    @objc func configureDashboardUrl() {
        let alert = NSAlert()
        alert.messageText = "Dashboard URL"
        alert.informativeText = "Enter the Clawdbot Control UI URL:"
        
        let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        textField.stringValue = settings.dashboardUrl
        alert.accessoryView = textField
        
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            settings.dashboardUrl = textField.stringValue
            settings.save()
        }
    }
    
    @objc func toggleAutoRestart() {
        settings.autoRestartEnabled.toggle()
        settings.save()
        updateMenu()
    }
    
    @objc func toggleNotifications() {
        settings.showNotifications.toggle()
        settings.save()
        updateMenu()
    }
    
    @objc func openDocs() {
        if let url = URL(string: "https://docs.molt.bot/") {
            NSWorkspace.shared.open(url)
        }
    }
    
    @objc func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Clawdbot Gateway Launcher"
        alert.informativeText = "Version 1.0.0\n\nA menu bar utility for managing the Clawdbot Gateway.\n\nhttps://docs.molt.bot/"
        alert.alertStyle = .informational
        alert.runModal()
    }
    
    @objc func quitApp() {
        stopGateway()
        monitorTimer?.invalidate()
        NSApp.terminate(nil)
    }
    
    // MARK: - Utilities
    
    func log(_ message: String) {
        let logFile = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".clawdbot-launcher")
            .appendingPathComponent("launcher.log")
        
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let logMessage = "\(timestamp) - \(message)\n"
        
        if let data = logMessage.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logFile.path) {
                if let handle = try? FileHandle(forWritingTo: logFile) {
                    handle.seekToEndOfFile()
                    handle.write(data)
                    handle.closeFile()
                }
            } else {
                try? FileManager.default.createDirectory(at: logFile.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? data.write(to: logFile)
            }
        }
    }
    
    func showNotification(title: String, body: String) {
        guard settings.showNotifications else { return }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Settings

struct LauncherSettings: Codable {
    var dashboardUrl: String = "http://127.0.0.1:18789/"
    var autoRestartEnabled: Bool = true
    var autoRestartIntervalSeconds: Int = 5
    var showNotifications: Bool = true
    
    static let settingsUrl: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".clawdbot-launcher")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("settings.json")
    }()
    
    static func load() -> LauncherSettings {
        guard let data = try? Data(contentsOf: settingsUrl),
              let settings = try? JSONDecoder().decode(LauncherSettings.self, from: data) else {
            let settings = LauncherSettings()
            settings.save()
            return settings
        }
        return settings
    }
    
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: Self.settingsUrl)
        }
    }
}

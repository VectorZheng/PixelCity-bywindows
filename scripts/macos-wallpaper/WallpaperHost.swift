import Cocoa
import CoreGraphics

@_cdecl("PixelCityWallpaperBootstrap")
public func PixelCityWallpaperBootstrap() {
    let processName = ProcessInfo.processInfo.processName.lowercased()
    guard processName.contains("godot") else { return }

    DispatchQueue.main.async {
        WallpaperHostController.shared.start()
    }
}

@MainActor
private final class WallpaperHostController: NSObject {
    static let shared = WallpaperHostController()

    private var statusItem: NSStatusItem?
    private weak var wallpaperWindow: NSWindow?
    private var attachTimer: Timer?
    private var watchdogTimer: Timer?
    private var selectedScreenIndex: Int = 0
    private var attachAttempts: Int = 0
    private let maxAttachAttempts: Int = 150 // 15s @ 100ms

    private let configFilePath: String
    private let sceneMode: String // "main" or "wallpaper"
    private let probeOnly: Bool

    private override init() {
        let env = ProcessInfo.processInfo.environment
        self.sceneMode = env["PIXEL_CITY_SCENE"] ?? "main"
        self.probeOnly = (env["PIXEL_CITY_WALLPAPER_PROBE"] == "1")
        if let idxStr = env["PIXEL_CITY_SCREEN_INDEX"], let idx = Int(idxStr), idx >= 0 {
            self.selectedScreenIndex = idx
        }
        if let explicitCfg = env["PIXEL_CITY_CONFIG_FILE"], !explicitCfg.isEmpty {
            self.configFilePath = explicitCfg
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let filename = (self.sceneMode == "wallpaper") ? "display.cfg" : "preview-display.cfg"
            self.configFilePath = appSupport
                .appendingPathComponent("PixelCity", isDirectory: true)
                .appendingPathComponent(filename)
                .path
        }
        super.init()
    }

    func start() {
        log("Bootstrap started (scene=\(sceneMode), config=\(configFilePath))")
        installObservers()
        setupStatusBar()
        scheduleAttachLoop()
    }

    // MARK: - Window Level & Desktop Layer Calculation

    private var targetDesktopWindowLevel: NSWindow.Level {
        let desktopLevel = Int(CGWindowLevelForKey(.desktopWindow))
        let desktopIconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
        // Place strictly above Finder's static wallpaper and strictly below desktop icons & widgets.
        let level = min(desktopLevel + 1, desktopIconLevel - 1)
        return NSWindow.Level(rawValue: level)
    }

    private func targetScreen() -> NSScreen? {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return NSScreen.main }
        let clamped = min(max(selectedScreenIndex, 0), screens.count - 1)
        return screens[clamped]
    }

    // MARK: - Window Discovery & Attachment

    private func scheduleAttachLoop() {
        attachTimer?.invalidate()
        attachAttempts = 0
        attachTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tryAttachToGodotWindow()
            }
        }
    }

    private func tryAttachToGodotWindow() {
        attachAttempts += 1
        guard let window = findGodotMainWindow() else {
            if attachAttempts >= maxAttachAttempts {
                log("Timed out waiting for Godot window after \(maxAttachAttempts) attempts.")
                attachTimer?.invalidate()
                attachTimer = nil
            }
            return
        }

        attachTimer?.invalidate()
        attachTimer = nil
        wallpaperWindow = window
        applyDesktopProperties(to: window)
        hideFromDock()
        startWatchdog()

        let desktopLvl = Int(CGWindowLevelForKey(.desktopWindow))
        let iconLvl = Int(CGWindowLevelForKey(.desktopIconWindow))
        log("Attached to Godot window '\(window.className)' at level=\(window.level.rawValue) (desktop=\(desktopLvl), icon=\(iconLvl))")

        if probeOnly {
            log("WALLPAPER_MACOS_PROBE_ATTACHED_OK")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                NSApp.terminate(nil)
            }
        }
    }

    private func findGodotMainWindow() -> NSWindow? {
        guard let app = NSApp else { return nil }
        let candidates = app.windows.filter { win in
            let cls = win.className
            if cls.contains("StatusBar") || cls.contains("NSMenu") || cls.contains("NSPopup") {
                return false
            }
            return win.contentView != nil && (cls.contains("Godot") || win.frame.width >= 200)
        }
        return candidates.first { $0.className.contains("Godot") } ?? candidates.first
    }

    private func applyDesktopProperties(to window: NSWindow) {
        guard let screen = targetScreen() else { return }

        window.styleMask = [.borderless]
        window.level = targetDesktopWindowLevel
        window.collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .ignoresCycle,
            .fullScreenNone
        ]
        window.ignoresMouseEvents = true
        window.isOpaque = true
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.canHide = false
        window.isMovable = false
        window.isMovableByWindowBackground = false
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(red: 0.035, green: 0.055, blue: 0.1, alpha: 1.0)

        let targetFrame = screen.frame
        if !window.frame.equalTo(targetFrame) {
            window.setFrame(targetFrame, display: true)
        }
        window.orderBack(nil)
    }

    private func hideFromDock() {
        if NSApp.activationPolicy() != .accessory {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private func startWatchdog() {
        watchdogTimer?.invalidate()
        watchdogTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.reassertWallpaperState()
            }
        }
    }

    private func reassertWallpaperState() {
        if wallpaperWindow == nil {
            wallpaperWindow = findGodotMainWindow()
        }
        guard let window = wallpaperWindow else { return }
        if window.level != targetDesktopWindowLevel || !window.ignoresMouseEvents {
            applyDesktopProperties(to: window)
        }
        if let screen = targetScreen(), !window.frame.equalTo(screen.frame) {
            window.setFrame(screen.frame, display: true)
        }
        hideFromDock()
    }

    // MARK: - System Event Observers

    private func installObservers() {
        let nc = NotificationCenter.default
        let ws = NSWorkspace.shared.notificationCenter

        nc.addObserver(
            self,
            selector: #selector(handleScreenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        nc.addObserver(
            self,
            selector: #selector(handleWindowChanged),
            name: NSWindow.didBecomeKeyNotification,
            object: nil
        )
        ws.addObserver(
            self,
            selector: #selector(handleSystemWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        ws.addObserver(
            self,
            selector: #selector(handleSystemWake),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }

    @objc private func handleScreenParametersChanged(_ note: Notification) {
        log("Screen parameters changed; re-fitting wallpaper.")
        rebuildMenu()
        reassertWallpaperState()
    }

    @objc private func handleWindowChanged(_ note: Notification) {
        guard let win = note.object as? NSWindow, win === wallpaperWindow else { return }
        // Never allow the desktop wallpaper window to stay key/active above desktop icons.
        win.orderBack(nil)
        reassertWallpaperState()
    }

    @objc private func handleSystemWake(_ note: Notification) {
        log("System/screen wake detected; re-asserting wallpaper level.")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.reassertWallpaperState()
        }
    }

    // MARK: - Menu Bar (NSStatusItem)

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            if let img = NSImage(systemSymbolName: "building.2.fill", accessibilityDescription: "深圳像素城市") {
                img.isTemplate = true
                button.image = img
            } else {
                button.title = "🏙"
            }
            button.toolTip = "深圳像素城市 · 桌面壁纸"
        }
        self.statusItem = item
        rebuildMenu()
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let titleItem = NSMenuItem(title: "深圳像素城市 · 动态壁纸", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        menu.addItem(.separator())

        // Display mode submenu
        let modeMenuItem = NSMenuItem(title: "显示模式", action: nil, keyEquivalent: "")
        let modeMenu = NSMenu()
        let currentMode = readConfigValue(key: "mode") ?? "sky"
        let choices: [(String, String)] = (sceneMode == "wallpaper")
            ? [("铺满裁切 (fill)", "fill"), ("完整适配 (fit)", "fit"), ("拉伸 (stretch)", "stretch"), ("放大天空 (sky)", "sky")]
            : [("铺满裁切 (fill)", "fill"), ("完整适配 (fit)", "fit"), ("放大场景 (sky)", "sky"), ("全景长条 (panorama)", "panorama")]

        for (label, value) in choices {
            let item = NSMenuItem(title: label, action: #selector(selectDisplayMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = value
            item.state = (currentMode == value) ? .on : .off
            modeMenu.addItem(item)
        }
        modeMenuItem.submenu = modeMenu
        menu.addItem(modeMenuItem)

        // HUD toggle
        let hudEnabled = (readConfigValue(key: "hud") ?? "true") != "false"
        let hudItem = NSMenuItem(title: "显示天空时钟 HUD", action: #selector(toggleHUD(_:)), keyEquivalent: "")
        hudItem.target = self
        hudItem.state = hudEnabled ? .on : .off
        menu.addItem(hudItem)

        // Multi-monitor screen selector
        let screens = NSScreen.screens
        if screens.count > 1 {
            let screenMenuItem = NSMenuItem(title: "目标显示器", action: nil, keyEquivalent: "")
            let screenMenu = NSMenu()
            for (idx, screen) in screens.enumerated() {
                let size = screen.frame.size
                let name = screen.localizedName
                let item = NSMenuItem(
                    title: "\(idx + 1). \(name) (\(Int(size.width))×\(Int(size.height)))",
                    action: #selector(selectScreen(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.tag = idx
                item.state = (idx == selectedScreenIndex) ? .on : .off
                screenMenu.addItem(item)
            }
            screenMenuItem.submenu = screenMenu
            menu.addItem(screenMenuItem)
        }

        menu.addItem(.separator())

        let refitItem = NSMenuItem(title: "重新校准壁纸层级", action: #selector(manualRefit), keyEquivalent: "r")
        refitItem.target = self
        menu.addItem(refitItem)

        let quitItem = NSMenuItem(title: "退出桌面壁纸", action: #selector(quitWallpaper), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    @objc private func selectDisplayMode(_ sender: NSMenuItem) {
        guard let mode = sender.representedObject as? String else { return }
        writeConfigValue(key: "mode", rawValue: "\"\(mode)\"")
        rebuildMenu()
    }

    @objc private func toggleHUD(_ sender: NSMenuItem) {
        let next = (sender.state != .on)
        writeConfigValue(key: "hud", rawValue: next ? "true" : "false")
        rebuildMenu()
    }

    @objc private func selectScreen(_ sender: NSMenuItem) {
        selectedScreenIndex = sender.tag
        reassertWallpaperState()
        rebuildMenu()
    }

    @objc private func manualRefit() {
        reassertWallpaperState()
    }

    @objc private func quitWallpaper() {
        NSApp.terminate(nil)
    }

    // MARK: - Godot ConfigFile (.cfg) Preserving Reader/Writer

    private func readConfigValue(key: String) -> String? {
        guard let content = try? String(contentsOfFile: configFilePath, encoding: .utf8) else {
            return nil
        }
        var inDisplay = false
        for rawLine in content.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("[") && line.hasSuffix("]") {
                inDisplay = (line == "[display]")
                continue
            }
            guard inDisplay, line.hasPrefix("\(key)=") else { continue }
            let val = String(line.dropFirst(key.count + 1)).trimmingCharacters(in: .whitespaces)
            return val.trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        }
        return nil
    }

    private func writeConfigValue(key: String, rawValue: String) {
        let dir = (configFilePath as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        var lines: [String] = []
        if let existing = try? String(contentsOfFile: configFilePath, encoding: .utf8) {
            lines = existing.components(separatedBy: .newlines)
        }

        var displaySectionIndex: Int?
        var inDisplay = false
        var updated = false

        for i in 0..<lines.count {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                if inDisplay && !updated {
                    lines.insert("\(key)=\(rawValue)", at: i)
                    updated = true
                    break
                }
                inDisplay = (trimmed == "[display]")
                if inDisplay { displaySectionIndex = i }
                continue
            }
            if inDisplay && trimmed.hasPrefix("\(key)=") {
                lines[i] = "\(key)=\(rawValue)"
                updated = true
                break
            }
        }

        if !updated {
            if displaySectionIndex != nil {
                lines.append("\(key)=\(rawValue)")
            } else {
                if !lines.isEmpty && !lines.last!.isEmpty { lines.append("") }
                lines.append("[display]")
                lines.append("\(key)=\(rawValue)")
            }
        }

        let output = lines.joined(separator: "\n") + "\n"
        try? output.write(toFile: configFilePath, atomically: true, encoding: .utf8)
    }

    private func log(_ message: String) {
        fputs("[PixelCityWallpaper] \(message)\n", stderr)
    }
}

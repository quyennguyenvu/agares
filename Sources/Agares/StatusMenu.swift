import AppKit
import CoreServices

/// A mark laid over the menu bar button: the warning badge, the update dot. Clicks pass through it to the button underneath.
private final class Badge: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// The menu bar item, the Dock behaviour, and the rule that only the menu bar item can quit the app.
final class StatusMenu: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let model = AppModel()
    private lazy var panel = Panel(model: model)
    // At its natural length the button is as wide as the item, margins included, so the marks laid over it are
    // inside it. Past the button's edge a mark shows on the focused display but is cut off on the others.
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var quitFromMenu = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        NSApp.mainMenu = Self.mainMenu()

        // Called by the model at the moment the state changes, so the letter switches without waiting for anything.
        model.stateChanged = { [weak self] in self?.refreshItem() }
        Diagnostics.start()
        model.start()
        refreshItem()
        if !model.trusted { panel.show() }
    }

    private func refreshItem() {
        let image = model.vietnameseOn ? Self.vImage : Self.eImage
        // This runs on every model change, so nothing is set that has not changed.
        if statusItem.button?.image !== image { statusItem.button?.image = image }
        let latest = model.availableVersion == nil
        if updateDot.isHidden != latest { updateDot.isHidden = latest }
        let badge = !model.trusted ? Self.accessibilityBadge : model.secureInput ? Self.secureInputBadge : nil
        if warningBadge.isHidden != (badge == nil) { warningBadge.isHidden = badge == nil }
        if let badge, warningBadge.image !== badge { warningBadge.image = badge }
    }

    private static let eImage = squareImage("e.square", "English")
    private static let vImage = squareImage("v.square", "Vietnamese")
    // 16pt makes a 19pt square, as tall as the other apps' icons; the default 13pt looks small beside them.
    private static func squareImage(_ symbol: String, _ description: String) -> NSImage? {
        NSImage(systemSymbolName: symbol, accessibilityDescription: description)?.withSymbolConfiguration(.init(pointSize: 16, weight: .regular))
    }
    // The badge's offset from the square's middle, just inside its lower right corner. Any lower and
    // the bottom of the badge is cut off on a 22pt menu bar.
    private static let badgeOffset = NSPoint(x: 7, y: 6)

    private static let accessibilityBadge = badgeImage("exclamationmark.triangle.fill", "Accessibility permission missing")
    private static let secureInputBadge = badgeImage("lock.circle.fill", "Secure Input on")

    private static func badgeImage(_ symbol: String, _ description: String) -> NSImage? {
        let size = NSImage.SymbolConfiguration(pointSize: 8, weight: .black)
        // Its own colours: left as a template it would take the menu bar's text colour.
        let colors = NSImage.SymbolConfiguration(paletteColors: [.black, .systemYellow])
        return NSImage(systemSymbolName: symbol, accessibilityDescription: description)?.withSymbolConfiguration(size.applying(colors))
    }

    /// A small yellow sign at the lower right of the square while Accessibility is missing or Secure Input is on.
    private lazy var warningBadge = mark(nil, offset: Self.badgeOffset)

    /// A dot in the square's colour, in the margin at its upper right, while a newer release is waiting.
    private lazy var updateDot = mark(
        NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "Update available")?.withSymbolConfiguration(.init(pointSize: 4, weight: .regular)),
        offset: NSPoint(x: 12.5, y: -6))

    /// A view of its own laid over the button, placed from the button's middle, which is the square's. It takes no
    /// room, so the square and the items beside this one stay where they are.
    private func mark(_ image: NSImage?, offset: NSPoint) -> NSImageView {
        let mark = Badge()
        mark.image = image
        mark.translatesAutoresizingMaskIntoConstraints = false
        if let button = statusItem.button {
            button.addSubview(mark)
            NSLayoutConstraint.activate([
                mark.centerXAnchor.constraint(equalTo: button.centerXAnchor, constant: offset.x),
                mark.centerYAnchor.constraint(equalTo: button.centerYAnchor, constant: offset.y),
            ])
        }
        return mark
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !model.trusted {
            add("Open Accessibility Settings…", #selector(openAccessibilitySettings), to: menu)
            menu.addItem(.separator())
        } else if model.secureInput {
            let holder = Diagnostics.secureInputHolder().flatMap { NSRunningApplication(processIdentifier: $0)?.localizedName }
            // No action, so the items show greyed out: they explain, there is nothing to click.
            menu.addItem(withTitle: "Paused: Secure Input Is On\(holder.map { " in \($0)" } ?? "")", action: nil, keyEquivalent: "")
            menu.addItem(withTitle: "Leave the password field to resume", action: nil, keyEquivalent: "")
            menu.addItem(.separator())
        }
        if let version = model.availableVersion {
            add("Version \(version.text) Available…", #selector(openReleasePage), to: menu)
            menu.addItem(.separator())
        }
        add("Vietnamese", #selector(toggleVietnamese), to: menu).state = model.vietnameseOn ? .on : .off
        menu.addItem(.separator())
        add("Open Agares…", #selector(openPanel), to: menu)
        add("Check for Updates…", #selector(checkForUpdates), to: menu)
        add("Diagnostics…", #selector(openDiagnostics), to: menu)
        menu.addItem(.separator())
        add("Quit Agares", #selector(quit), to: menu)
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func toggleVietnamese() {
        model.toggle()
    }

    @objc private func openPanel() {
        panel.show()
    }

    @objc private func checkForUpdates() {
        model.checkForUpdates()
    }

    @objc private func openDiagnostics() {
        model.showDiagnostics()
        panel.show()
    }

    @objc private func openReleasePage() {
        model.openReleasePage()
    }

    @objc private func openAccessibilitySettings() {
        model.openAccessibilitySettings()
    }

    @objc private func quit() {
        quitFromMenu = true
        NSApp.terminate(nil)
    }

    // MARK: Dock and quitting

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel.show()
        return false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if quitFromMenu || Self.systemIsShuttingDown() { return .terminateNow }
        // The Dock's Quit, like any other request to quit, only puts the panel away.
        panel.close()
        return .terminateCancel
    }

    /// Logout, restart and shutdown must still be able to quit the app.
    private static func systemIsShuttingDown() -> Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        guard let reason = event?.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))?.enumCodeValue else { return false }
        let systemWide = [kAELogOut, kAEReallyLogOut, kAERestart, kAEShutDown, kAEShowRestartDialog, kAEShowShutdownDialog]
        return systemWide.map { OSType($0) }.contains(reason)
    }

    /// No Quit item on purpose. The Edit menu makes copy and paste work in the panel's text field.
    private static func mainMenu() -> NSMenu {
        let app = NSMenu()
        app.addItem(withTitle: "Hide Agares", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Close Panel", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        // With no Quit item, ⌘Q would do nothing at all. An unlisted second shortcut makes it close the panel.
        let alsoClose = app.addItem(withTitle: "Close Panel", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "q")
        alsoClose.isHidden = true
        alsoClose.allowsKeyEquivalentWhenHidden = true
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let main = NSMenu()
        for menu in [app, edit] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }
}

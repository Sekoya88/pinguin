import AppKit

@MainActor
final class MenuBarController: NSObject {
    private let statusItem: NSStatusItem
    private let onToggle: () -> Void
    private let onWave: () -> Void
    private let onSettings: () -> Void
    private let onQuit: () -> Void

    init(
        onToggle: @escaping () -> Void,
        onWave: @escaping () -> Void,
        onSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.onToggle = onToggle
        self.onWave = onWave
        self.onSettings = onSettings
        self.onQuit = onQuit
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "Pinguin") {
                image.isTemplate = true
                button.image = image
            }
            button.title = " 🐧"
            button.toolTip = "Pinguin — menu (⌘Q pour quitter)"
        }

        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(item("Afficher / Masquer le pingouin", action: #selector(toggle), key: "m"))
        menu.addItem(item("Coucou 👋", action: #selector(wave), key: "w"))
        menu.addItem(.separator())
        menu.addItem(item("Réglages…", action: #selector(openSettings), key: ","))
        menu.addItem(.separator())
        let quitItem = item("Quitter Pinguin", action: #selector(quit), key: "q")
        quitItem.attributedTitle = NSAttributedString(
            string: "Quitter Pinguin",
            attributes: [.foregroundColor: NSColor.systemPink]
        )
        menu.addItem(quitItem)
        return menu
    }

    private func item(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let menuItem = NSMenuItem(title: title, action: action, keyEquivalent: key)
        menuItem.target = self
        return menuItem
    }

    @objc private func toggle() { onToggle() }
    @objc private func wave() { onWave() }
    @objc private func openSettings() { onSettings() }
    @objc private func quit() { onQuit() }
}

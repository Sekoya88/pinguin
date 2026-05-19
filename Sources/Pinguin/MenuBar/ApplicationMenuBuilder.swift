import AppKit

@MainActor
enum ApplicationMenuBuilder {
    static func install(
        onToggle: @escaping () -> Void,
        onWave: @escaping () -> Void,
        onSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        let mainMenu = NSMenu()

        // Menu application « Pinguin » (barre macOS en haut)
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu(title: "Pinguin")
        appItem.submenu = appMenu

        appMenu.addItem(NSMenuItem(title: "À propos de Pinguin", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""))
        appMenu.addItem(.separator())
        appMenu.addItem(menuItem("Réglages…", action: #selector(AppMenuActions.openSettings), key: ",", target: AppMenuActions.shared))
        appMenu.addItem(.separator())
        appMenu.addItem(menuItem("Masquer Pinguin", action: #selector(NSApplication.hide(_:)), key: "h", target: nil))
        appMenu.addItem(menuItem("Quitter Pinguin", action: #selector(NSApplication.terminate(_:)), key: "q", target: nil))
        AppMenuActions.shared.onSettings = onSettings
        AppMenuActions.shared.onQuit = onQuit

        // Menu « Pingouin » actions rapides
        let penguinItem = NSMenuItem(title: "Pingouin", action: nil, keyEquivalent: "")
        mainMenu.addItem(penguinItem)
        let penguinMenu = NSMenu(title: "Pingouin")
        penguinItem.submenu = penguinMenu
        penguinMenu.addItem(menuItem("Afficher / Masquer", action: #selector(AppMenuActions.toggle), key: "m", target: AppMenuActions.shared))
        penguinMenu.addItem(menuItem("Coucou 👋", action: #selector(AppMenuActions.wave), key: "w", target: AppMenuActions.shared))
        AppMenuActions.shared.onToggle = onToggle
        AppMenuActions.shared.onWave = onWave

        NSApp.mainMenu = mainMenu
    }

    private static func menuItem(_ title: String, action: Selector, key: String, target: AnyObject?) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }
}

@MainActor
final class AppMenuActions: NSObject {
    static let shared = AppMenuActions()
    var onToggle: (() -> Void)?
    var onWave: (() -> Void)?
    var onSettings: (() -> Void)?
    var onQuit: (() -> Void)?

    @objc func toggle() { onToggle?() }
    @objc func wave() { onWave?() }
    @objc func openSettings() { onSettings?() }
}

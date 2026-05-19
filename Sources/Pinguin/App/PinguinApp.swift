import AppKit
import SwiftUI

@main
enum PinguinMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarController: MenuBarController!
    private var floatingPanelController: FloatingPanelController!
    private var settingsWindowController: SettingsWindowController!
    private var wanderController: PenguinWanderController!
    private var chatViewModel: ChatViewModel!
    private var rootViewModel: RootViewModel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        fputs("🐧 Pinguin: lancement…\n", stderr)
        OpenAIConfiguration.bootstrapFromEnvironment()

        rootViewModel = RootViewModel()
        chatViewModel = ChatViewModel(root: rootViewModel)
        settingsWindowController = SettingsWindowController()

        let rootView = RootView(
            viewModel: rootViewModel,
            chatViewModel: chatViewModel,
            onOpenSettings: { [weak self] in self?.openSettings() },
            onLayoutChange: { [weak self] layout in
                self?.floatingPanelController.setLayout(layout)
            },
            onChatOpenChange: { [weak self] open in
                guard let self else { return }
                self.floatingPanelController.setChatOpen(open)
                if open {
                    self.wanderController.pause()
                    self.floatingPanelController.focusPanel()
                } else {
                    self.wanderController.resume()
                }
            },
            onDragStart: { [weak self] in
                self?.wanderController.pause()
            },
            onDragEnd: { [weak self] in
                self?.wanderController.resume(after: 1.0)
            },
            onQuit: { NSApp.terminate(nil) }
        )

        let hostingView = TransparentHostingView(rootView: rootView)
        PenguinSpriteCatalog.preload()
        let panel = PenguinDisplayMetrics.panelSize
        hostingView.frame = NSRect(x: 0, y: 0, width: panel.width, height: panel.height)

        floatingPanelController = FloatingPanelController(contentView: hostingView)

        wanderController = PenguinWanderController()
        wanderController.onFacingChange = { [weak self] left in
            self?.rootViewModel.facingLeft = left
        }
        wanderController.onWalkingChange = { [weak self] walking in
            self?.rootViewModel.isWalking = walking
        }
        wanderController.attach(to: floatingPanelController)

        ApplicationMenuBuilder.install(
            onToggle: { [weak self] in self?.toggleVisibility() },
            onWave: { [weak self] in self?.rootViewModel.wave() },
            onSettings: { [weak self] in self?.openSettings() },
            onQuit: { NSApp.terminate(nil) }
        )

        menuBarController = MenuBarController(
            onToggle: { [weak self] in self?.toggleVisibility() },
            onWave: { [weak self] in self?.rootViewModel.wave() },
            onSettings: { [weak self] in self?.openSettings() },
            onQuit: { NSApp.terminate(nil) }
        )

        rootViewModel.onDragStart = { [weak self] event in
            self?.floatingPanelController.beginDrag(with: event)
        }
        rootViewModel.onDrag = { [weak self] event in
            self?.floatingPanelController.drag(with: event)
        }

        floatingPanelController.show()
        rootViewModel.startIdleLife()

        fputs("🐧 Pinguin prêt — 3 frames, promenade + coucou. Double-clic pour discuter.\n", stderr)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func toggleVisibility() {
        if floatingPanelController.isVisible {
            floatingPanelController.hide()
            wanderController.pause()
        } else {
            floatingPanelController.show()
            wanderController.resume()
        }
    }

    private func openSettings() {
        wanderController.pause()
        settingsWindowController.show { [weak self] in
            self?.floatingPanelController.resetPosition()
            self?.wanderController.resume()
        }
    }
}

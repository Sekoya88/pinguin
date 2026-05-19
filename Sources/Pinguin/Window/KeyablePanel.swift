import AppKit

/// NSPanel qui accepte le clavier (TextField dans la bulle de chat).
final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

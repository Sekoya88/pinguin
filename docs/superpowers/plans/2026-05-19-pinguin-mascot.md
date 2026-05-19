# Pinguin Mascot Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship a native macOS floating penguin pet with animations, drag-anywhere, OpenAI GPT-4o chat (bubble + expandable panel), menu bar and context menus.

**Architecture:** Swift 6 executable package; AppKit `NSPanel` hosts SwiftUI penguin + chat; `PenguinStateMachine` drives Lottie loops; `OpenAIService` streams SSE; API key in Keychain.

**Tech Stack:** Swift 6, Swift Package Manager, AppKit, SwiftUI, Lottie (lottie-spm), URLSession, Security framework (Keychain)

**Spec:** `docs/superpowers/specs/2026-05-19-pinguin-mascot-design.md`

---

## File map

| Path | Responsibility |
|------|----------------|
| `Package.swift` | SPM app target + test target + Lottie dependency |
| `Sources/Pinguin/App/PinguinApp.swift` | `@main`, wires controllers |
| `Sources/Pinguin/MenuBar/MenuBarController.swift` | `NSStatusItem` menu |
| `Sources/Pinguin/Window/FloatingPanelController.swift` | `NSPanel`, drag, position persistence |
| `Sources/Pinguin/Penguin/PenguinState.swift` | State + event enums |
| `Sources/Pinguin/Penguin/PenguinStateMachine.swift` | Transitions |
| `Sources/Pinguin/Penguin/PenguinPersona.swift` | System prompt |
| `Sources/Pinguin/Penguin/PenguinView.swift` | SwiftUI + Lottie binding |
| `Sources/Pinguin/Chat/ChatMessage.swift` | Message model |
| `Sources/Pinguin/Chat/ChatViewModel.swift` | Send, stream, history |
| `Sources/Pinguin/Chat/ChatBubbleView.swift` | Compact UI |
| `Sources/Pinguin/Chat/ChatPanelView.swift` | Expanded UI |
| `Sources/Pinguin/Chat/ChatCoordinator.swift` | Bubble vs panel host |
| `Sources/Pinguin/Menu/ContextMenuBuilder.swift` | Right-click `NSMenu` |
| `Sources/Pinguin/AI/OpenAIStreamParser.swift` | SSE line parser |
| `Sources/Pinguin/AI/OpenAIService.swift` | Streaming API client |
| `Sources/Pinguin/AI/OpenAIError.swift` | Typed errors |
| `Sources/Pinguin/Security/KeychainStore.swift` | Save/load/delete key |
| `Sources/Pinguin/Settings/SettingsView.swift` | API key + model |
| `Sources/Pinguin/Settings/SettingsWindowController.swift` | Settings window |
| `Resources/Animations/penguin_idle.json` | Lottie placeholder |
| `Resources/Animations/penguin_wave.json` | Lottie placeholder |
| `Tests/PinguinTests/PenguinStateMachineTests.swift` | State tests |
| `Tests/PinguinTests/OpenAIStreamParserTests.swift` | Parser tests |

---

### Task 1: Swift package scaffold

**Files:**
- Create: `Package.swift`
- Create: `Sources/Pinguin/App/PinguinApp.swift` (minimal stub)

- [ ] **Step 1: Write Package.swift**

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Pinguin",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Pinguin", targets: ["Pinguin"]),
    ],
    dependencies: [
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.4.0"),
    ],
    targets: [
        .executableTarget(
            name: "Pinguin",
            dependencies: [
                .product(name: "Lottie", package: "lottie-spm"),
            ],
            path: "Sources/Pinguin",
            resources: [.process("../../Resources")]
        ),
        .testTarget(
            name: "PinguinTests",
            dependencies: ["Pinguin"],
            path: "Tests/PinguinTests"
        ),
    ]
)
```

- [ ] **Step 2: Minimal app entry**

```swift
import AppKit

@main
struct PinguinApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // wired in Task 3+
    }
}
```

- [ ] **Step 3: Verify package resolves**

Run: `cd /Users/nicolas/Documents/workspace/Pinguin && swift package resolve`  
Expected: `Resolved` with lottie-spm, no errors

- [ ] **Step 4: Commit**

```bash
git init
git add Package.swift Sources/Pinguin/App/PinguinApp.swift docs/
git commit -m "chore: scaffold Pinguin Swift package"
```

---

### Task 2: Penguin state machine (TDD)

**Files:**
- Create: `Sources/Pinguin/Penguin/PenguinState.swift`
- Create: `Sources/Pinguin/Penguin/PenguinStateMachine.swift`
- Create: `Tests/PinguinTests/PenguinStateMachineTests.swift`

- [ ] **Step 1: Write failing tests**

```swift
import XCTest
@testable import Pinguin

final class PenguinStateMachineTests: XCTestCase {
    func testIdleWaveReturnsToIdle() {
        var sm = PenguinStateMachine()
        XCTAssertEqual(sm.state, .idle)
        sm.send(.tapWave)
        XCTAssertEqual(sm.state, .wave)
        sm.send(.animationEnded)
        XCTAssertEqual(sm.state, .idle)
    }

    func testThinkingToTalkingToIdle() {
        var sm = PenguinStateMachine()
        sm.send(.startThinking)
        XCTAssertEqual(sm.state, .think)
        sm.send(.startTalking)
        XCTAssertEqual(sm.state, .talk)
        sm.send(.stopTalking)
        XCTAssertEqual(sm.state, .idle)
    }
}
```

- [ ] **Step 2: Run tests — expect fail**

Run: `swift test --filter PenguinStateMachineTests`  
Expected: FAIL — types not found

- [ ] **Step 3: Implement state machine**

`PenguinState.swift`:

```swift
enum PenguinState: Equatable {
    case idle, wave, think, talk
}

enum PenguinEvent: Equatable {
    case tapWave, animationEnded, startThinking, startTalking, stopTalking
}
```

`PenguinStateMachine.swift`:

```swift
struct PenguinStateMachine {
    private(set) var state: PenguinState = .idle

    mutating func send(_ event: PenguinEvent) {
        switch (state, event) {
        case (_, .tapWave) where state == .idle:
            state = .wave
        case (.wave, .animationEnded):
            state = .idle
        case (_, .startThinking):
            state = .think
        case (.think, .startTalking), (.idle, .startTalking):
            state = .talk
        case (.talk, .stopTalking), (.think, .stopTalking):
            state = .idle
        default:
            break
        }
    }

    var lottieAnimationName: String {
        switch state {
        case .idle: return "penguin_idle"
        case .wave: return "penguin_wave"
        case .think: return "penguin_idle"
        case .talk: return "penguin_idle"
        }
    }
}
```

- [ ] **Step 4: Run tests — expect pass**

Run: `swift test --filter PenguinStateMachineTests`  
Expected: 2 tests PASS

- [ ] **Step 5: Commit**

```bash
git add Sources/Pinguin/Penguin Tests/PinguinTests
git commit -m "feat: add penguin animation state machine"
```

---

### Task 3: OpenAI stream parser (TDD)

**Files:**
- Create: `Sources/Pinguin/AI/OpenAIStreamParser.swift`
- Create: `Tests/PinguinTests/OpenAIStreamParserTests.swift`

- [ ] **Step 1: Write failing test**

```swift
import XCTest
@testable import Pinguin

final class OpenAIStreamParserTests: XCTestCase {
    func testParsesContentDelta() throws {
        let line = #"data: {"choices":[{"delta":{"content":"Bonjour"}}]}"#
        let delta = try OpenAIStreamParser.parse(line: line)
        XCTAssertEqual(delta, "Bonjour")
    }

    func testDoneLineReturnsNil() throws {
        XCTAssertNil(try OpenAIStreamParser.parse(line: "data: [DONE]"))
    }
}
```

- [ ] **Step 2: Run — expect fail**

Run: `swift test --filter OpenAIStreamParserTests`

- [ ] **Step 3: Implement parser**

```swift
import Foundation

enum OpenAIStreamParser {
    struct Chunk: Decodable {
        struct Choice: Decodable {
            struct Delta: Decodable { let content: String? }
            let delta: Delta
        }
        let choices: [Choice]
    }

    static func parse(line: String) throws -> String? {
        guard line.hasPrefix("data: ") else { return nil }
        let payload = String(line.dropFirst(6))
        if payload == "[DONE]" { return nil }
        let data = Data(payload.utf8)
        let chunk = try JSONDecoder().decode(Chunk.self, from: data)
        return chunk.choices.first?.delta.content
    }
}
```

- [ ] **Step 4: Run — expect pass**

Run: `swift test --filter OpenAIStreamParserTests`

- [ ] **Step 5: Commit**

```bash
git add Sources/Pinguin/AI Tests/PinguinTests
git commit -m "feat: add OpenAI SSE stream parser"
```

---

### Task 4: Keychain store

**Files:**
- Create: `Sources/Pinguin/Security/KeychainStore.swift`

- [ ] **Step 1: Implement KeychainStore**

```swift
import Foundation
import Security

enum KeychainStore {
    private static let service = "com.pinguin.openai"
    private static let account = "api-key"

    static func saveAPIKey(_ key: String) throws {
        let data = Data(key.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.osStatus(status) }
    }

    static func loadAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8) else { return nil }
        return key
    }

    static func deleteAPIKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum KeychainError: Error {
    case osStatus(OSStatus)
}
```

- [ ] **Step 2: Manual verify**

Build app later; in Settings, save key, quit, relaunch, confirm `loadAPIKey()` non-nil via debugger.

- [ ] **Step 3: Commit**

```bash
git add Sources/Pinguin/Security
git commit -m "feat: store OpenAI API key in Keychain"
```

---

### Task 5: OpenAI streaming service

**Files:**
- Create: `Sources/Pinguin/AI/OpenAIError.swift`
- Create: `Sources/Pinguin/Penguin/PenguinPersona.swift`
- Create: `Sources/Pinguin/AI/OpenAIService.swift`

- [ ] **Step 1: Persona + errors**

`PenguinPersona.swift`:

```swift
enum PenguinPersona {
    static let systemPrompt = """
    Tu es Pinguin, une mascotte pingouin adorable sur macOS. Tu tutoies l'utilisateur.
    Réponses courtes et chaleureuses. Tu peux faire des blagues glacées. Langue: français.
    """
}
```

`OpenAIError.swift`:

```swift
enum OpenAIError: LocalizedError {
    case missingAPIKey, invalidResponse, http(Int), network(Error)
    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "Clé API manquante"
        case .invalidResponse: return "Réponse invalide"
        case .http(401): return "Clé API invalide"
        case .http(429): return "Trop de requêtes"
        case .http(let c): return "Erreur OpenAI (\(c))"
        case .network: return "Pas de connexion"
        }
    }
}
```

- [ ] **Step 2: Implement OpenAIService**

```swift
import Foundation

struct ChatTurn: Codable {
    let role: String
    let content: String
}

struct OpenAIService {
    let model: String

    func streamChat(messages: [ChatTurn]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let apiKey = KeychainStore.loadAPIKey() else {
                        throw OpenAIError.missingAPIKey
                    }
                    var req = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
                    req.httpMethod = "POST"
                    req.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                    req.addValue("application/json", forHTTPHeaderField: "Content-Type")
                    let body: [String: Any] = [
                        "model": model,
                        "stream": true,
                        "messages": messages.map { ["role": $0.role, "content": $0.content] },
                    ]
                    req.httpBody = try JSONSerialization.data(withJSONObject: body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: req)
                    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                        throw OpenAIError.http(http.statusCode)
                    }
                    for try await line in bytes.lines {
                        if let delta = try OpenAIStreamParser.parse(line: line) {
                            continuation.yield(delta)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
```

- [ ] **Step 3: Commit**

```bash
git add Sources/Pinguin/AI Sources/Pinguin/Penguin/PenguinPersona.swift
git commit -m "feat: add streaming OpenAI chat service"
```

---

### Task 6: Floating panel + drag

**Files:**
- Create: `Sources/Pinguin/Window/FloatingPanelController.swift`
- Modify: `Sources/Pinguin/App/PinguinApp.swift`

- [ ] **Step 1: FloatingPanelController**

```swift
import AppKit

final class FloatingPanelController {
    private let panel: NSPanel
    private var dragOrigin: NSPoint = .zero

    init(contentView: NSView) {
        panel = NSPanel(
            contentRect: NSRect(x: 200, y: 200, width: 420, height: 520),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hasShadow = false
        panel.isMovableByWindowBackground = false
        panel.contentView = contentView
        restorePosition()
    }

    func show() { panel.makeKeyAndOrderFront(nil) }
    func hide() { panel.orderOut(nil) }
    var isVisible: Bool { panel.isVisible }

    func beginDrag(with event: NSEvent) {
        dragOrigin = panel.frame.origin
    }

    func drag(with event: NSEvent) {
        let delta = NSPoint(x: event.deltaX, y: -event.deltaY)
        var frame = panel.frame
        frame.origin = NSPoint(x: dragOrigin.x + delta.x, y: dragOrigin.y + delta.y)
        panel.setFrame(frame, display: true)
        UserDefaults.standard.set(frame.origin.x, forKey: "panelOriginX")
        UserDefaults.standard.set(frame.origin.y, forKey: "panelOriginY")
    }

    private func restorePosition() {
        let x = UserDefaults.standard.double(forKey: "panelOriginX")
        let y = UserDefaults.standard.double(forKey: "panelOriginY")
        guard x != 0 || y != 0 else { return }
        var frame = panel.frame
        frame.origin = NSPoint(x: x, y: y)
        panel.setFrame(frame, display: false)
    }
}
```

- [ ] **Step 2: Wire in AppDelegate** (placeholder `NSView` until Task 7)

- [ ] **Step 3: Run app**

Run: `swift run Pinguin`  
Expected: transparent panel appears, draggable via controller hooks

- [ ] **Step 4: Commit**

```bash
git add Sources/Pinguin/Window Sources/Pinguin/App
git commit -m "feat: add floating NSPanel with position persistence"
```

---

### Task 7: Penguin Lottie view

**Files:**
- Create: `Resources/Animations/penguin_idle.json` (minimal valid Lottie JSON or copy from lottiefiles.com placeholder)
- Create: `Resources/Animations/penguin_wave.json`
- Create: `Sources/Pinguin/Penguin/PenguinView.swift`

- [ ] **Step 1: Add placeholder Lottie files**

Download minimal penguin idle/wave JSON into `Resources/Animations/` (or use simple circle animation for CI).

- [ ] **Step 2: PenguinView**

```swift
import SwiftUI
import Lottie

struct PenguinView: View {
    @Binding var stateMachine: PenguinStateMachine

    var body: some View {
        LottieView(animation: .named(stateMachine.lottieAnimationName))
            .playing(loopMode: stateMachine.state == .wave ? .playOnce : .loop)
            .frame(width: 160, height: 160)
            .onChange(of: stateMachine.state) { _, new in
                if new == .wave {
                    // animationEnded sent via timer or Lottie completion callback
                }
            }
    }
}
```

Wire `animationEnded` when Lottie `playOnce` completes (use `LottieAnimationView` wrapper with completion handler).

- [ ] **Step 3: Verify animation loops in running app**

- [ ] **Step 4: Commit**

```bash
git add Resources Sources/Pinguin/Penguin
git commit -m "feat: render penguin Lottie animations"
```

---

### Task 8: Chat UI (bubble + panel)

**Files:**
- Create: `Sources/Pinguin/Chat/ChatMessage.swift`
- Create: `Sources/Pinguin/Chat/ChatViewModel.swift`
- Create: `Sources/Pinguin/Chat/ChatBubbleView.swift`
- Create: `Sources/Pinguin/Chat/ChatPanelView.swift`
- Create: `Sources/Pinguin/Chat/ChatCoordinator.swift`

- [ ] **Step 1: ChatMessage + ViewModel**

```swift
struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let role: String
    var content: String
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var input = ""
    @Published var isExpanded = false
    @Published var errorMessage: String?
    @Published var isLoading = false

    private let ai = OpenAIService(model: UserDefaults.standard.string(forKey: "openAIModel") ?? "gpt-4o")
    var stateMachine: PenguinStateMachine

    init(stateMachine: PenguinStateMachine) {
        self.stateMachine = stateMachine
    }

    func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        input = ""
        messages.append(ChatMessage(role: "user", content: text))
        var assistant = ChatMessage(role: "assistant", content: "")
        messages.append(assistant)
        let idx = messages.count - 1
        isLoading = true
        stateMachine.send(.startThinking)
        errorMessage = nil
        do {
            var turns = [ChatTurn(role: "system", content: PenguinPersona.systemPrompt)]
            turns += messages.dropLast().map { ChatTurn(role: $0.role, content: $0.content) }
            var first = true
            for try await delta in ai.streamChat(messages: turns) {
                if first { stateMachine.send(.startTalking); first = false }
                messages[idx].content += delta
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            messages.remove(at: idx)
        }
        isLoading = false
        stateMachine.send(.stopTalking)
    }
}
```

- [ ] **Step 2: ChatBubbleView + ChatPanelView**

Bubble: `TextField` + Send button + last assistant preview + expand button.  
Panel: `ScrollView` + `ForEach(messages)` + input bar + collapse button.

- [ ] **Step 3: ChatCoordinator in NSHostingView inside panel**

Layout: `ZStack(alignment: .bottomLeading)` — penguin bottom-left, chat top-right.

- [ ] **Step 4: Manual test** — send message, see stream, expand/collapse

- [ ] **Step 5: Commit**

```bash
git add Sources/Pinguin/Chat
git commit -m "feat: add compact chat bubble and expandable panel"
```

---

### Task 9: Menu bar + context menu

**Files:**
- Create: `Sources/Pinguin/MenuBar/MenuBarController.swift`
- Create: `Sources/Pinguin/Menu/ContextMenuBuilder.swift`
- Modify: `Sources/Pinguin/App/PinguinApp.swift`

- [ ] **Step 1: MenuBarController**

```swift
final class MenuBarController {
    private let item: NSStatusItem
    var onToggle: (() -> Void)?
    var onWave: (() -> Void)?
    var onSettings: (() -> Void)?
    var onQuit: (() -> Void)?

    init() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🐧"
        item.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Afficher / Masquer", action: #selector(toggle), keyEquivalent: "")
        menu.addItem(withTitle: "Coucou 👋", action: #selector(wave), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Réglages…", action: #selector(settings), keyEquivalent: ",")
        menu.addItem(withTitle: "Quitter", action: #selector(quit), keyEquivalent: "q")
        return menu
    }
    // wire selectors to closures
}
```

- [ ] **Step 2: ContextMenuBuilder** — same actions on right-click penguin area

- [ ] **Step 3: AppDelegate** connects toggle/wave/settings/quit

- [ ] **Step 4: Commit**

```bash
git add Sources/Pinguin/MenuBar Sources/Pinguin/Menu
git commit -m "feat: add menu bar and context menus"
```

---

### Task 10: Settings window

**Files:**
- Create: `Sources/Pinguin/Settings/SettingsView.swift`
- Create: `Sources/Pinguin/Settings/SettingsWindowController.swift`

- [ ] **Step 1: SettingsView (SwiftUI)**

Fields: SecureField API key, Picker model (`gpt-4o`, `gpt-4o-mini`), Save, Clear, Test (one non-stream completion), Reset position.

- [ ] **Step 2: SettingsWindowController** — standard `NSWindow` + `NSHostingView`

- [ ] **Step 3: Open from menu bar + context menu**

- [ ] **Step 4: Commit**

```bash
git add Sources/Pinguin/Settings
git commit -m "feat: add settings for API key and model"
```

---

### Task 11: Integration + README

**Files:**
- Modify: `Sources/Pinguin/App/PinguinApp.swift` (full wiring)
- Create: `README.md`

- [ ] **Step 1: Wire all controllers in AppDelegate**

- [ ] **Step 2: README** — build (`swift run`), first-run Keychain setup, OpenAI key link

- [ ] **Step 3: Full manual checklist**

1. `swift run Pinguin`
2. Menu bar → Réglages → paste API key → Save
3. Drag penguin across screen
4. Click → bubble → ask question → streaming
5. Expand panel → history visible
6. Menu Coucou → wave animation
7. Hide/show from menu bar
8. Quit

- [ ] **Step 4: Run all unit tests**

Run: `swift test`  
Expected: all PASS

- [ ] **Step 5: Commit**

```bash
git add README.md Sources/Pinguin/App
git commit -m "docs: add README and complete app integration"
```

---

## Manual test checklist (post-build)

- [ ] Penguin draggable on multiple displays
- [ ] Position restored after relaunch
- [ ] Bubble ↔ panel toggle
- [ ] GPT-4o streaming works
- [ ] No API key → friendly error + settings link
- [ ] Context menu + menu bar actions
- [ ] API key not in UserDefaults/logs

---

## Execution handoff

Plan complete. Implementation options:

1. **Subagent-Driven** — fresh subagent per task, review between tasks  
2. **Inline Execution** — implement all tasks in this session with checkpoints

Which approach?

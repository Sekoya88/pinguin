import Foundation
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var input = ""
    @Published var isExpanded = false
    @Published var isChatVisible = false
    @Published var errorMessage: String?
    @Published var isLoading = false
    @Published var focusInputToken = 0

    private let root: RootViewModel
    private let maxHistoryTurns = 24

    private var ai: OpenAIService {
        OpenAIService()
    }

    init(root: RootViewModel) {
        self.root = root
    }

    func openChat() {
        isChatVisible = true
        focusInputToken += 1
        if OpenAIConfiguration.resolveAPIKey() == nil {
            errorMessage = OpenAIError.missingAPIKey.errorDescription
        }
    }

    func closeChat() {
        isChatVisible = false
        isExpanded = false
    }

    func toggleChat() {
        if isChatVisible {
            closeChat()
        } else {
            openChat()
        }
    }

    func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard !isLoading else { return }

        guard OpenAIConfiguration.resolveAPIKey() != nil else {
            errorMessage = OpenAIError.missingAPIKey.errorDescription
            return
        }

        input = ""
        errorMessage = nil
        messages.append(ChatMessage(role: "user", content: text))

        let assistant = ChatMessage(role: "assistant", content: "")
        messages.append(assistant)
        let assistantIndex = messages.count - 1

        isLoading = true
        root.send(.startThinking)

        do {
            var turns = [ChatTurn(role: "system", content: PenguinPersona.systemPrompt)]
            let history = messages.dropLast().suffix(maxHistoryTurns)
            for message in history {
                let content = message.content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !content.isEmpty else { continue }
                turns.append(ChatTurn(role: message.role, content: content))
            }

            var firstToken = true
            for try await delta in ai.streamChat(messages: turns) {
                if firstToken {
                    root.send(.startTalking)
                    firstToken = false
                }
                messages[assistantIndex].content += delta
            }

            if messages[assistantIndex].content.isEmpty {
                messages[assistantIndex].content = "… (réponse vide)"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            if messages.indices.contains(assistantIndex), messages[assistantIndex].content.isEmpty {
                messages.remove(at: assistantIndex)
            }
        }

        isLoading = false
        root.send(.stopTalking)
    }
}

import SwiftUI

struct ChatBubbleView: View {
    @ObservedObject var viewModel: ChatViewModel
    var onOpenSettings: () -> Void
    var onQuit: () -> Void

    @FocusState private var inputFocused: Bool

    var body: some View {
        PinguinChatChrome {
            VStack(alignment: .leading, spacing: 12) {
                ChatHeaderBar(
                    title: "Pinguin-GPT",
                    onClose: { viewModel.closeChat() },
                    onExpand: { withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { viewModel.isExpanded = true } },
                    onQuit: onQuit
                )

                messagePreview

                HStack(spacing: 8) {
                    TextField("Ton message…", text: $viewModel.input)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(inputFocused ? PinguinTheme.sky : PinguinTheme.sky.opacity(0.35), lineWidth: inputFocused ? 2 : 1)
                        )
                        .focused($inputFocused)
                        .onSubmit { Task { await viewModel.send() } }

                    Button {
                        Task { await viewModel.send() }
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.body.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                LinearGradient(colors: [PinguinTheme.sky, PinguinTheme.blush.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isLoading || viewModel.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .shadow(color: PinguinTheme.sky.opacity(0.35), radius: 6, y: 3)
                }
            }
            .padding(16)
        }
        .overlay(alignment: .bottomLeading) {
            SpeechTail()
                .offset(x: 22, y: 18)
        }
        .frame(width: 308)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { inputFocused = true }
        }
        .onChange(of: viewModel.focusInputToken) { _, _ in inputFocused = true }
    }

    @ViewBuilder
    private var messagePreview: some View {
        if let error = viewModel.errorMessage {
            Text(error).font(.caption).foregroundStyle(.red)
            Button("Réglages", action: onOpenSettings)
                .buttonStyle(.borderedProminent)
                .tint(PinguinTheme.sky)
                .controlSize(.small)
        } else if let last = viewModel.messages.last(where: { $0.role == "assistant" }) {
            Text(last.content.isEmpty ? (viewModel.isLoading ? "Je réfléchis… 🐧✨" : "Pose-moi une question !") : last.content)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PinguinTheme.navy.opacity(0.85))
                .lineLimit(5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(PinguinTheme.ice.opacity(0.7), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            Text("Coucou ! Écris-moi ci-dessous 👇")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PinguinTheme.navy.opacity(0.6))
        }
    }
}

private struct SpeechTail: View {
    var body: some View {
        ZStack {
            Circle().fill(PinguinTheme.ice.opacity(0.95)).frame(width: 14, height: 14)
            Circle().fill(PinguinTheme.ice.opacity(0.9)).frame(width: 9, height: 9).offset(x: -8, y: 10)
        }
    }
}

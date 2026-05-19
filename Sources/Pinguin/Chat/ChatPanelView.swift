import SwiftUI

struct ChatPanelView: View {
    @ObservedObject var viewModel: ChatViewModel
    var onOpenSettings: () -> Void
    var onQuit: () -> Void

    @FocusState private var inputFocused: Bool

    var body: some View {
        PinguinChatChrome {
            VStack(spacing: 0) {
                ChatHeaderBar(
                    title: "Pinguin-GPT",
                    onClose: { viewModel.closeChat() },
                    onCollapse: { withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { viewModel.isExpanded = false } },
                    onQuit: onQuit
                )
                .padding(.horizontal, 16)
                .padding(.top, 16)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(viewModel.messages) { message in
                            messageRow(message)
                        }
                        if let error = viewModel.errorMessage {
                            Text(error).font(.caption).foregroundStyle(.red)
                            Button("Réglages", action: onOpenSettings)
                                .buttonStyle(.borderedProminent)
                                .tint(PinguinTheme.sky)
                                .controlSize(.small)
                        }
                        if viewModel.isLoading {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.small)
                                Text("Pinguin réfléchit…").font(.caption).foregroundStyle(PinguinTheme.navy.opacity(0.6))
                            }
                            .padding(.leading, 8)
                        }
                    }
                    .padding(16)
                }
                .frame(maxHeight: .infinity)

                Divider().opacity(0.35)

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

                    Button { Task { await viewModel.send() } } label: {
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
                }
                .padding(16)
            }
        }
        .frame(width: 380, height: 480)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { inputFocused = true }
        }
        .onChange(of: viewModel.focusInputToken) { _, _ in inputFocused = true }
    }

    @ViewBuilder
    private func messageRow(_ message: ChatMessage) -> some View {
        let isUser = message.role == "user"
        HStack {
            if isUser { Spacer(minLength: 24) }
            Text(message.content.isEmpty && viewModel.isLoading ? "…" : message.content)
                .font(.body)
                .foregroundStyle(PinguinTheme.navy)
                .padding(11)
                .background(
                    isUser
                        ? AnyShapeStyle(LinearGradient(colors: [PinguinTheme.sky.opacity(0.35), PinguinTheme.blush.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(PinguinTheme.ice.opacity(0.85)),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            if !isUser { Spacer(minLength: 24) }
        }
    }
}

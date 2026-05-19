import AppKit
import SwiftUI

struct RootView: View {
    @ObservedObject var viewModel: RootViewModel
    @ObservedObject var chatViewModel: ChatViewModel
    var onOpenSettings: () -> Void
    var onLayoutChange: (PanelLayout) -> Void
    var onChatOpenChange: (Bool) -> Void
    var onDragStart: () -> Void
    var onDragEnd: () -> Void
    var onQuit: () -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear

            if chatViewModel.isChatVisible {
                VStack(alignment: .leading, spacing: 0) {
                    if chatViewModel.isExpanded {
                        ChatPanelView(viewModel: chatViewModel, onOpenSettings: onOpenSettings, onQuit: onQuit)
                    } else {
                        ChatBubbleView(viewModel: chatViewModel, onOpenSettings: onOpenSettings, onQuit: onQuit)
                    }
                    Color.clear.frame(height: 140)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 4)
                .padding(.leading, 4)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.88, anchor: .bottomLeading).combined(with: .opacity),
                    removal: .scale(scale: 0.92, anchor: .bottomLeading).combined(with: .opacity)
                ))
                .zIndex(2)
            }

            ZStack {
                PenguinView(
                    stateMachine: $viewModel.stateMachine,
                    facingLeft: viewModel.facingLeft,
                    isWalking: viewModel.isWalking,
                    onAnimationEnded: { viewModel.animationEnded() }
                )

                PenguinDragView(
                    onDragStart: { event in
                        onDragStart()
                        viewModel.onDragStart?(event)
                    },
                    onDrag: { viewModel.onDrag?($0) },
                    onDragEnd: { onDragEnd() },
                    onDoubleClick: {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                            chatViewModel.openChat()
                        }
                    }
                )
            }
            .frame(
                width: PenguinDisplayMetrics.panelWidth,
                height: PenguinDisplayMetrics.panelHeight
            )
            .help("Double-clic : discuter · Glisser : déplacer")
            .contextMenu { contextMenu }
            .zIndex(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
        .onAppear { syncLayout() }
        .onChange(of: chatViewModel.isChatVisible) { _, visible in
            onChatOpenChange(visible)
            syncLayout()
        }
        .onChange(of: chatViewModel.isExpanded) { _, _ in syncLayout() }
        .animation(.spring(response: 0.34, dampingFraction: 0.78), value: chatViewModel.isChatVisible)
        .animation(.spring(response: 0.34, dampingFraction: 0.78), value: chatViewModel.isExpanded)
    }

    private func syncLayout() {
        let layout: PanelLayout
        if !chatViewModel.isChatVisible {
            layout = .penguinOnly
        } else if chatViewModel.isExpanded {
            layout = .chatExpanded
        } else {
            layout = .chatBubble
        }
        onLayoutChange(layout)
    }

    @ViewBuilder
    private var contextMenu: some View {
        Button("Discuter…") { chatViewModel.openChat() }
        Button("Coucou 👋") { viewModel.wave() }
        Divider()
        Button("Masquer le chat") { chatViewModel.closeChat() }
        Button("Réglages…", action: onOpenSettings)
        Divider()
        Button("Quitter Pinguin") { onQuit() }
    }
}

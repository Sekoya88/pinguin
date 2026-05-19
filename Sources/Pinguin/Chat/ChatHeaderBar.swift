import SwiftUI

struct ChatHeaderBar: View {
    let title: String
    let onClose: () -> Void
    var onExpand: (() -> Void)?
    var onCollapse: (() -> Void)?
    var onQuit: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Text("🐧")
                    .font(.title3)
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(PinguinTheme.navy)
            }
            Spacer(minLength: 4)
            if let onCollapse {
                headerButton(systemName: "arrow.down.right.and.arrow.up.left", help: "Réduire", tint: PinguinTheme.sky, action: onCollapse)
            }
            if let onExpand {
                headerButton(systemName: "arrow.up.left.and.arrow.down.right", help: "Agrandir", tint: PinguinTheme.sky, action: onExpand)
            }
            headerButton(systemName: "xmark.circle.fill", help: "Fermer le chat", tint: .secondary, action: onClose)
            if let onQuit {
                headerButton(systemName: "power", help: "Quitter Pinguin (⌘Q)", tint: PinguinTheme.blush, action: onQuit)
            }
        }
    }

    private func headerButton(systemName: String, help: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.title3.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .padding(4)
                .background(Circle().fill(.white.opacity(0.65)))
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

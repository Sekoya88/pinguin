import SwiftUI

enum PinguinTheme {
    static let sky = Color(red: 0.45, green: 0.72, blue: 0.98)
    static let ice = Color(red: 0.88, green: 0.95, blue: 1.0)
    static let blush = Color(red: 1.0, green: 0.55, blue: 0.68)
    static let navy = Color(red: 0.12, green: 0.18, blue: 0.32)
    static let shadow = Color.black.opacity(0.22)

    static var chatGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.92),
                ice.opacity(0.88),
                sky.opacity(0.15),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var chatBorder: LinearGradient {
        LinearGradient(
            colors: [.white.opacity(0.75), sky.opacity(0.45), blush.opacity(0.25)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct PinguinChatChrome<Content: View>: View {
  @ViewBuilder var content: () -> Content

  var body: some View {
    content()
      .background {
        ZStack {
          RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(PinguinTheme.chatGradient)
          RoundedRectangle(cornerRadius: 20, style: .continuous)
            .stroke(PinguinTheme.chatBorder, lineWidth: 1.5)
          RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(
              LinearGradient(
                colors: [.white.opacity(0.35), .clear],
                startPoint: .top,
                endPoint: .center
              )
            )
        }
      }
      .shadow(color: PinguinTheme.shadow, radius: 22, y: 12)
  }
}

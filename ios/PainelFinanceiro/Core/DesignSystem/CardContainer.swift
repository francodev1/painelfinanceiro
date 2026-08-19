import SwiftUI

struct CardContainer: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.appSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.appLine, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardContainer())
    }
}

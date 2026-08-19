import SwiftUI

extension Color {
    // Exceção deliberada à regra de "sempre Asset Catalog" do Spec 2 — ver
    // Global Constraints deste plano: cores de categoria em gráfico devem
    // ficar fixas independente do tema, ao contrário de cores de UI.
    init(hex: String) {
        let value = UInt64(hex.dropFirst(), radix: 16) ?? 0
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

enum CategoryColors {
    static let palette: [Color] = [
        Color(hex: "#16302B"), Color(hex: "#4C7A5D"), Color(hex: "#B8862E"), Color(hex: "#C4432B"),
        Color(hex: "#7A6A8A"), Color(hex: "#3E6B8A"), Color(hex: "#8A7A4C"), Color(hex: "#9B4B3E"),
        Color(hex: "#5A7A6E"), Color(hex: "#A67A9A"), Color(hex: "#6E5A3E"), Color(hex: "#7A7A7A"),
    ]

    static func color(at index: Int) -> Color {
        palette[index % palette.count]
    }
}

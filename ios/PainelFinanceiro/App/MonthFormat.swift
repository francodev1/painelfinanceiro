import Foundation

enum MonthFormat {
    private static let monthNames = [
        "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
        "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro",
    ]

    static func label(for ym: String) -> String {
        let parts = ym.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, parts[1] >= 1, parts[1] <= 12 else { return ym }
        return "\(monthNames[parts[1] - 1]) de \(parts[0])"
    }

    static func currentMonth() -> String {
        let now = Date()
        let calendar = Calendar(identifier: .gregorian)
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        return String(format: "%04d-%02d", year, month)
    }
}

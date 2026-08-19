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

    /// Today as a `YYYY-MM-DD` calendar string. Computed in UTC to match this
    /// spec's convention that dates are pure calendar strings with no timezone
    /// semantics — the same reason `TransactionFormView` forces a UTC calendar
    /// on its `DatePicker`.
    static func today() -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date()
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        let day = calendar.component(.day, from: now)
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// Three-letter month abbreviation ("Ago") for tight axis labels, where the
    /// full `label(for:)` form would collide at iPhone chart widths.
    static func shortLabel(for ym: String) -> String {
        let full = label(for: ym)
        guard let firstWord = full.split(separator: " ").first else { return full }
        return String(firstWord.prefix(3))
    }

    static func currentMonth() -> String {
        let now = Date()
        let calendar = Calendar(identifier: .gregorian)
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        return String(format: "%04d-%02d", year, month)
    }
}

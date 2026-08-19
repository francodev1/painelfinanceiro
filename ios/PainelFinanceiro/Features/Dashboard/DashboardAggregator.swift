import Foundation

struct CategoryTotal: Equatable {
    let name: String
    let value: Double
}

struct MonthTotal: Equatable {
    let month: String
    let value: Double
}

struct DashboardSummary: Equatable {
    let totalSpent: Double
    let byCategory: [CategoryTotal]
    let last6: [MonthTotal]
}

enum DashboardAggregator {
    static func compute(monthTransactions: [Transaction], rangeTransactions: [Transaction], month: String) -> DashboardSummary {
        let totalSpent = monthTransactions.reduce(0) { $0 + $1.value }

        var byCategoryMap: [String: Double] = [:]
        for transaction in monthTransactions {
            byCategoryMap[transaction.category, default: 0] += transaction.value
        }
        let byCategory = byCategoryMap
            .map { CategoryTotal(name: $0.key, value: $0.value) }
            .sorted { $0.value > $1.value }

        var months: [String] = []
        var cursor = month
        for _ in 0..<6 {
            months.insert(cursor, at: 0)
            cursor = shiftMonth(cursor, by: -1)
        }
        let last6 = months.map { ym -> MonthTotal in
            let total = rangeTransactions
                .filter { $0.date.hasPrefix(ym) }
                .reduce(0) { $0 + $1.value }
            return MonthTotal(month: ym, value: total)
        }

        return DashboardSummary(totalSpent: totalSpent, byCategory: byCategory, last6: last6)
    }

    static func shiftMonth(_ ym: String, by delta: Int) -> String {
        let parts = ym.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2 else { return ym }
        var year = parts[0]
        var month = parts[1] + delta
        while month < 1 { month += 12; year -= 1 }
        while month > 12 { month -= 12; year += 1 }
        return String(format: "%04d-%02d", year, month)
    }
}

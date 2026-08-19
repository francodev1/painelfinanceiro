# iOS Dashboard & Transactions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the first two real feature screens — Dashboard ("Visão Geral") and Transactions ("Lançamentos") — backed by live Supabase data, replacing their `PlaceholderScreen` tabs and closing the "+" tab's sheet with a real create-transaction form.

**Architecture:** Same layered pattern as Specs 1-2: protocol-backed repositories (`TransactionRepositoring`, `DashboardRepositoring`) with live PostgREST implementations and test mocks; business logic that isn't pure view layout (month math, category/6-month aggregation, search/filter) extracted into pure functions or `@Observable` view models, unit-tested without network; SwiftUI views consume the view models and are verified by build success.

**Tech Stack:** Swift 6, SwiftUI, Swift Charts, XCTest, `supabase-swift` (unchanged from Spec 1).

**Spec:** `docs/superpowers/specs/2026-08-19-ios-dashboard-transactions-design.md`

## Global Constraints

- `Transaction.date` is `String` ("YYYY-MM-DD"), never `Date`/`DateFormatter` — matches the web app's own string-based date handling, avoids unnecessary timezone conversion for a pure calendar-day field.
- `Transaction.value`/monetary fields are `Double`, matching the web app's own numeric handling at this app's scale.
- Month-range queries always use `.gte("date", from).lt("date", to)` with `to` exclusive (the first day of the following month) — same strategy as the web app.
- Aggregation (category totals, 6-month trend) happens client-side in a pure Swift function, never in a new Postgres view/function — preserves the "don't touch the backend unless required" rule from Spec 1, and matches the web app's own client-side aggregation.
- `CategoryColors`' 12-color chart palette is a deliberate, scoped exception to Spec 2's "no hardcoded hex, always Asset Catalog" rule: chart categorical colors must stay visually consistent regardless of light/dark mode (that's what makes a category recognizable by color across appearance changes), unlike UI chrome colors, which must adapt for contrast. A `Color(hex:)` helper is added for this one use only — do not use it anywhere else.
- pt-BR user-facing strings throughout, matching Specs 1-2.
- Every repository sits behind a protocol with a mock, per Specs 1-2's established pattern.

---

## File Structure

```
ios/PainelFinanceiro/
├── Models/
│   └── Transaction.swift
├── Core/DesignSystem/
│   └── CategoryColors.swift
├── Features/
│   ├── Dashboard/
│   │   ├── DashboardRepositoring.swift
│   │   ├── DashboardAggregator.swift
│   │   ├── DashboardViewModel.swift
│   │   └── DashboardView.swift
│   └── Transactions/
│       ├── TransactionRepositoring.swift
│       ├── TransactionsViewModel.swift
│       ├── TransactionsView.swift
│       ├── TransactionFormViewModel.swift
│       └── TransactionFormView.swift
├── App/
│   ├── MonthSwitcher.swift
│   ├── MonthFormat.swift
│   ├── SessionRouter.swift        (modify — HouseholdStatus.exists carries householdId)
│   ├── RootView.swift             (modify — passes householdId/userId to MainTabView)
│   └── MainTabView.swift          (modify — real Dashboard/Transações tabs, "+" sheet)
└── PainelFinanceiroTests/
    ├── Support/
    │   ├── TransactionRepositoryMock.swift
    │   └── DashboardRepositoryMock.swift
    ├── TransactionRepositoryMockTests.swift
    ├── DashboardRepositoryMockTests.swift
    ├── DashboardAggregatorTests.swift
    ├── MonthFormatTests.swift
    ├── DashboardViewModelTests.swift
    ├── TransactionFormViewModelTests.swift
    ├── TransactionsViewModelTests.swift
    └── SessionRouterTests.swift   (modify — HouseholdStatus.exists(householdId:))
```

---

### Task 1: `Transaction` model, `TransactionConstants`, `CategoryColors`

**Files:**
- Create: `ios/PainelFinanceiro/Models/Transaction.swift`
- Create: `ios/PainelFinanceiro/Core/DesignSystem/CategoryColors.swift`

**Interfaces:**
- Produces: `enum TransactionType: String, Codable, CaseIterable { case fixed = "Fixo", variable = "Variável" }`; `struct Transaction: Codable, Equatable, Identifiable { let id: UUID; let householdId: UUID; var date: String; var description: String; var category: String; var paymentMethod: String; var type: TransactionType; var value: Double; var paid: Bool; let createdBy: UUID?; let createdAt: String }`; `enum TransactionConstants { static let categories: [String]; static let paymentMethods: [String] }`; `enum CategoryColors { static func color(at index: Int) -> Color }`; `extension Color { init(hex: String) }`.

No unit test — pure data types and a color helper, verified by app build (following Spec 1's precedent for models with no independent logic).

- [ ] **Step 1: Implement `Transaction.swift`**

`ios/PainelFinanceiro/Models/Transaction.swift`:

```swift
import Foundation

enum TransactionType: String, Codable, CaseIterable {
    case fixed = "Fixo"
    case variable = "Variável"
}

struct Transaction: Codable, Equatable, Identifiable {
    let id: UUID
    let householdId: UUID
    var date: String
    var description: String
    var category: String
    var paymentMethod: String
    var type: TransactionType
    var value: Double
    var paid: Bool
    let createdBy: UUID?
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value, paid
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

enum TransactionConstants {
    static let categories = [
        "Moradia", "Alimentação", "Transporte", "Saúde", "Educação", "Lazer",
        "Cartão de Crédito", "Dívidas/Empréstimos", "Assinaturas", "Cuidado Pessoal", "Filhos/Pets", "Outros",
    ]
    static let paymentMethods = ["Dinheiro", "Pix", "Débito", "Crédito", "Boleto", "Transferência"]
}
```

- [ ] **Step 2: Implement `CategoryColors.swift`**

`ios/PainelFinanceiro/Core/DesignSystem/CategoryColors.swift`:

```swift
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
```

- [ ] **Step 3: Verify the app still builds**

Run: `xcodegen generate` from `ios/`, then
`xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20`
Expected: `BUILD SUCCEEDED`.

- [ ] **Step 4: Commit**

```bash
git add ios/PainelFinanceiro/Models/Transaction.swift ios/PainelFinanceiro/Core/DesignSystem/CategoryColors.swift
git commit -m "feat(ios): add Transaction model, constants, and category chart colors"
```

---

### Task 2: `TransactionRepositoring`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Transactions/TransactionRepositoring.swift`
- Create: `ios/PainelFinanceiroTests/Support/TransactionRepositoryMock.swift`
- Test: `ios/PainelFinanceiroTests/TransactionRepositoryMockTests.swift`

**Interfaces:**
- Consumes: `Transaction`, `TransactionType` (Task 1), `SupabaseClient.shared` (Spec 1).
- Produces: `protocol TransactionRepositoring: Sendable { func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction]; func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction; func updateTransaction(id: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws; func setPaid(id: UUID, paid: Bool) async throws; func deleteTransaction(id: UUID) async throws }`, `LiveTransactionRepository: TransactionRepositoring`, `TransactionRepositoryMock: TransactionRepositoring` (test target).

Note: the protocol is declared `Sendable` from the start (Spec 1's final review established this as the house style — never `nonisolated(unsafe)` at call sites).

- [ ] **Step 1: Write the failing test for the mock's own behavior**

`ios/PainelFinanceiroTests/Support/TransactionRepositoryMock.swift`:

```swift
import Foundation
@testable import PainelFinanceiro

final class TransactionRepositoryMock: TransactionRepositoring, @unchecked Sendable {
    private(set) var fetchCalls: [(from: String, to: String)] = []
    var transactionsToReturn: [Transaction] = []
    var createError: Error?
    private(set) var createCalls: [(date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double)] = []
    var stubbedCreatedTransaction: Transaction?
    private(set) var updateCalls: [(id: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double)] = []
    private(set) var setPaidCalls: [(id: UUID, paid: Bool)] = []
    private(set) var deleteCalls: [UUID] = []

    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction] {
        fetchCalls.append((from, to))
        return transactionsToReturn
    }

    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction {
        createCalls.append((date, description, category, paymentMethod, type, value))
        if let createError { throw createError }
        return stubbedCreatedTransaction ?? Transaction(
            id: UUID(), householdId: householdId, date: date, description: description,
            category: category, paymentMethod: paymentMethod, type: type, value: value,
            paid: false, createdBy: createdBy, createdAt: ""
        )
    }

    func updateTransaction(id: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws {
        updateCalls.append((id, date, description, category, paymentMethod, type, value))
    }

    func setPaid(id: UUID, paid: Bool) async throws {
        setPaidCalls.append((id, paid))
    }

    func deleteTransaction(id: UUID) async throws {
        deleteCalls.append(id)
    }
}
```

`ios/PainelFinanceiroTests/TransactionRepositoryMockTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class TransactionRepositoryMockTests: XCTestCase {
    func test_fetchTransactions_recordsCallAndReturnsStubbedValue() async throws {
        let mock = TransactionRepositoryMock()
        let stub = Transaction(id: UUID(), householdId: UUID(), date: "2026-08-01", description: "Mercado", category: "Alimentação", paymentMethod: "Pix", type: .variable, value: 100, paid: false, createdBy: nil, createdAt: "")
        mock.transactionsToReturn = [stub]

        let result = try await mock.fetchTransactions(householdId: UUID(), from: "2026-08-01", to: "2026-09-01")

        XCTAssertEqual(result, [stub])
        XCTAssertEqual(mock.fetchCalls.first?.from, "2026-08-01")
        XCTAssertEqual(mock.fetchCalls.first?.to, "2026-09-01")
    }

    func test_createTransaction_success_recordsCallAndReturnsTransaction() async throws {
        let mock = TransactionRepositoryMock()
        let householdId = UUID()
        let userId = UUID()

        let result = try await mock.createTransaction(householdId: householdId, createdBy: userId, date: "2026-08-01", description: "Aluguel", category: "Moradia", paymentMethod: "Débito", type: .fixed, value: 1500)

        XCTAssertEqual(result.description, "Aluguel")
        XCTAssertEqual(mock.createCalls.first?.description, "Aluguel")
        XCTAssertEqual(mock.createCalls.first?.value, 1500)
    }

    func test_deleteTransaction_recordsCall() async throws {
        let mock = TransactionRepositoryMock()
        let id = UUID()

        try await mock.deleteTransaction(id: id)

        XCTAssertEqual(mock.deleteCalls, [id])
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionRepositoryMockTests | tail -30`
Expected: FAIL — `TransactionRepositoring`/`TransactionRepositoryMock` do not exist.

- [ ] **Step 3: Implement `TransactionRepositoring` and `LiveTransactionRepository`**

`ios/PainelFinanceiro/Features/Transactions/TransactionRepositoring.swift`:

```swift
import Foundation
import Supabase

protocol TransactionRepositoring: Sendable {
    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction]
    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction
    func updateTransaction(id: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws
    func setPaid(id: UUID, paid: Bool) async throws
    func deleteTransaction(id: UUID) async throws
}

private struct TransactionInsert: Encodable {
    let householdId: UUID
    let createdBy: UUID
    let date: String
    let description: String
    let category: String
    let paymentMethod: String
    let type: TransactionType
    let value: Double
    let paid: Bool

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case createdBy = "created_by"
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value, paid
    }
}

private struct TransactionUpdate: Encodable {
    let date: String
    let description: String
    let category: String
    let paymentMethod: String
    let type: TransactionType
    let value: Double

    enum CodingKeys: String, CodingKey {
        case date, description, category
        case paymentMethod = "payment_method"
        case type, value
    }
}

final class LiveTransactionRepository: TransactionRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchTransactions(householdId: UUID, from: String, to: String) async throws -> [Transaction] {
        try await client
            .from("transactions")
            .select()
            .eq("household_id", value: householdId)
            .gte("date", value: from)
            .lt("date", value: to)
            .order("date", ascending: false)
            .execute()
            .value
    }

    func createTransaction(householdId: UUID, createdBy: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws -> Transaction {
        let insert = TransactionInsert(
            householdId: householdId, createdBy: createdBy, date: date, description: description,
            category: category, paymentMethod: paymentMethod, type: type, value: value, paid: false
        )
        return try await client
            .from("transactions")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value
    }

    func updateTransaction(id: UUID, date: String, description: String, category: String, paymentMethod: String, type: TransactionType, value: Double) async throws {
        let update = TransactionUpdate(date: date, description: description, category: category, paymentMethod: paymentMethod, type: type, value: value)
        try await client.from("transactions").update(update).eq("id", value: id).execute()
    }

    func setPaid(id: UUID, paid: Bool) async throws {
        try await client.from("transactions").update(["paid": paid]).eq("id", value: id).execute()
    }

    func deleteTransaction(id: UUID) async throws {
        try await client.from("transactions").delete().eq("id", value: id).execute()
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionRepositoryMockTests | tail -30`
Expected: PASS, all 3 tests green. Adjust `LiveTransactionRepository`'s exact PostgREST call syntax if the installed `supabase-swift` version differs — the protocol and mock stay unchanged. If `.update(["paid": paid])` (a plain dictionary literal) doesn't satisfy the SDK's `Encodable` requirement for `update(_:)`, define a tiny private `PaidUpdate: Encodable { let paid: Bool }` struct instead and use that.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Transactions/TransactionRepositoring.swift ios/PainelFinanceiroTests/Support/TransactionRepositoryMock.swift ios/PainelFinanceiroTests/TransactionRepositoryMockTests.swift
git commit -m "feat(ios): add TransactionRepositoring with live Supabase implementation"
```

---

### Task 3: `DashboardRepositoring`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Dashboard/DashboardRepositoring.swift`
- Create: `ios/PainelFinanceiroTests/Support/DashboardRepositoryMock.swift`
- Test: `ios/PainelFinanceiroTests/DashboardRepositoryMockTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient.shared` (Spec 1).
- Produces: `protocol DashboardRepositoring: Sendable { func fetchIncome(householdId: UUID, month: String) async throws -> Double; func saveIncome(householdId: UUID, month: String, income: Double) async throws; func fetchTotalCardInvoices(householdId: UUID) async throws -> Double; func fetchTotalDebts(householdId: UUID) async throws -> Double }`, `LiveDashboardRepository: DashboardRepositoring`, `DashboardRepositoryMock: DashboardRepositoring` (test target).

- [ ] **Step 1: Write the failing test for the mock's own behavior**

`ios/PainelFinanceiroTests/Support/DashboardRepositoryMock.swift`:

```swift
import Foundation
@testable import PainelFinanceiro

final class DashboardRepositoryMock: DashboardRepositoring, @unchecked Sendable {
    var incomeToReturn: Double = 0
    private(set) var saveIncomeCalls: [(month: String, income: Double)] = []
    var totalCardInvoicesToReturn: Double = 0
    var totalDebtsToReturn: Double = 0

    func fetchIncome(householdId: UUID, month: String) async throws -> Double {
        incomeToReturn
    }

    func saveIncome(householdId: UUID, month: String, income: Double) async throws {
        saveIncomeCalls.append((month, income))
    }

    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double {
        totalCardInvoicesToReturn
    }

    func fetchTotalDebts(householdId: UUID) async throws -> Double {
        totalDebtsToReturn
    }
}
```

`ios/PainelFinanceiroTests/DashboardRepositoryMockTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class DashboardRepositoryMockTests: XCTestCase {
    func test_fetchIncome_returnsConfiguredValue() async throws {
        let mock = DashboardRepositoryMock()
        mock.incomeToReturn = 5000
        let result = try await mock.fetchIncome(householdId: UUID(), month: "2026-08")
        XCTAssertEqual(result, 5000)
    }

    func test_saveIncome_recordsCall() async throws {
        let mock = DashboardRepositoryMock()
        try await mock.saveIncome(householdId: UUID(), month: "2026-08", income: 5000)
        XCTAssertEqual(mock.saveIncomeCalls.first?.month, "2026-08")
        XCTAssertEqual(mock.saveIncomeCalls.first?.income, 5000)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardRepositoryMockTests | tail -30`
Expected: FAIL — `DashboardRepositoring`/`DashboardRepositoryMock` do not exist.

- [ ] **Step 3: Implement `DashboardRepositoring` and `LiveDashboardRepository`**

`ios/PainelFinanceiro/Features/Dashboard/DashboardRepositoring.swift`:

```swift
import Foundation
import Supabase

protocol DashboardRepositoring: Sendable {
    func fetchIncome(householdId: UUID, month: String) async throws -> Double
    func saveIncome(householdId: UUID, month: String, income: Double) async throws
    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double
    func fetchTotalDebts(householdId: UUID) async throws -> Double
}

private struct IncomeRow: Decodable {
    let income: Double
}

private struct InvoiceRow: Decodable {
    let invoice: Double
}

private struct DebtRow: Decodable {
    let currentValue: Double

    enum CodingKeys: String, CodingKey {
        case currentValue = "current_value"
    }
}

private struct IncomeUpsert: Encodable {
    let householdId: UUID
    let month: String
    let income: Double

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case month, income
    }
}

final class LiveDashboardRepository: DashboardRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchIncome(householdId: UUID, month: String) async throws -> Double {
        let rows: [IncomeRow] = try await client
            .from("monthly_income")
            .select("income")
            .eq("household_id", value: householdId)
            .eq("month", value: month)
            .execute()
            .value
        return rows.first?.income ?? 0
    }

    func saveIncome(householdId: UUID, month: String, income: Double) async throws {
        try await client
            .from("monthly_income")
            .upsert(IncomeUpsert(householdId: householdId, month: month, income: income), onConflict: "household_id,month")
            .execute()
    }

    func fetchTotalCardInvoices(householdId: UUID) async throws -> Double {
        let rows: [InvoiceRow] = try await client
            .from("cards")
            .select("invoice")
            .eq("household_id", value: householdId)
            .execute()
            .value
        return rows.reduce(0) { $0 + $1.invoice }
    }

    func fetchTotalDebts(householdId: UUID) async throws -> Double {
        let rows: [DebtRow] = try await client
            .from("debts")
            .select("current_value")
            .eq("household_id", value: householdId)
            .execute()
            .value
        return rows.reduce(0) { $0 + $1.currentValue }
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardRepositoryMockTests | tail -30`
Expected: PASS, both tests green. Adjust `LiveDashboardRepository`'s exact PostgREST call syntax if the installed SDK version differs.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Dashboard/DashboardRepositoring.swift ios/PainelFinanceiroTests/Support/DashboardRepositoryMock.swift ios/PainelFinanceiroTests/DashboardRepositoryMockTests.swift
git commit -m "feat(ios): add DashboardRepositoring for income/invoices/debts totals"
```

---

### Task 4: `DashboardAggregator` and `MonthFormat`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Dashboard/DashboardAggregator.swift`
- Create: `ios/PainelFinanceiro/App/MonthFormat.swift`
- Test: `ios/PainelFinanceiroTests/DashboardAggregatorTests.swift`
- Test: `ios/PainelFinanceiroTests/MonthFormatTests.swift`

**Interfaces:**
- Consumes: `Transaction` (Task 1).
- Produces: `struct CategoryTotal: Equatable { let name: String; let value: Double }`, `struct MonthTotal: Equatable { let month: String; let value: Double }`, `struct DashboardSummary: Equatable { let totalSpent: Double; let byCategory: [CategoryTotal]; let last6: [MonthTotal] }`, `enum DashboardAggregator { static func compute(monthTransactions: [Transaction], rangeTransactions: [Transaction], month: String) -> DashboardSummary; static func shiftMonth(_ ym: String, by delta: Int) -> String }`, `enum MonthFormat { static func label(for ym: String) -> String; static func currentMonth() -> String }`.

- [ ] **Step 1: Write the failing tests**

`ios/PainelFinanceiroTests/DashboardAggregatorTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class DashboardAggregatorTests: XCTestCase {
    private func makeTransaction(date: String, category: String, value: Double) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: date, description: "x", category: category, paymentMethod: "Pix", type: .variable, value: value, paid: false, createdBy: nil, createdAt: "")
    }

    func test_compute_sumsTotalSpentFromMonthTransactions() {
        let month = [makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100), makeTransaction(date: "2026-08-10", category: "Lazer", value: 50)]
        let summary = DashboardAggregator.compute(monthTransactions: month, rangeTransactions: [], month: "2026-08")
        XCTAssertEqual(summary.totalSpent, 150)
    }

    func test_compute_groupsByCategoryDescending() {
        let month = [
            makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100),
            makeTransaction(date: "2026-08-06", category: "Alimentação", value: 50),
            makeTransaction(date: "2026-08-10", category: "Lazer", value: 200),
        ]
        let summary = DashboardAggregator.compute(monthTransactions: month, rangeTransactions: [], month: "2026-08")
        XCTAssertEqual(summary.byCategory, [
            CategoryTotal(name: "Lazer", value: 200),
            CategoryTotal(name: "Alimentação", value: 150),
        ])
    }

    func test_compute_last6_hasSixEntriesEndingAtGivenMonth() {
        let range = [makeTransaction(date: "2026-03-10", category: "Outros", value: 10), makeTransaction(date: "2026-08-01", category: "Outros", value: 20)]
        let summary = DashboardAggregator.compute(monthTransactions: [], rangeTransactions: range, month: "2026-08")
        XCTAssertEqual(summary.last6.map(\.month), ["2026-03", "2026-04", "2026-05", "2026-06", "2026-07", "2026-08"])
        XCTAssertEqual(summary.last6.first?.value, 10)
        XCTAssertEqual(summary.last6.last?.value, 20)
    }

    func test_shiftMonth_wrapsAcrossYearBoundary() {
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-01", by: -1), "2025-12")
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-12", by: 1), "2027-01")
        XCTAssertEqual(DashboardAggregator.shiftMonth("2026-08", by: -5), "2026-03")
    }
}
```

`ios/PainelFinanceiroTests/MonthFormatTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class MonthFormatTests: XCTestCase {
    func test_label_formatsPortugueseMonthAndYear() {
        XCTAssertEqual(MonthFormat.label(for: "2026-08"), "Agosto de 2026")
        XCTAssertEqual(MonthFormat.label(for: "2026-01"), "Janeiro de 2026")
    }
}
```

- [ ] **Step 2: Run and verify they fail**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardAggregatorTests -only-testing:PainelFinanceiroTests/MonthFormatTests | tail -30`
Expected: FAIL — `DashboardAggregator`/`MonthFormat` do not exist.

- [ ] **Step 3: Implement `DashboardAggregator` and `MonthFormat`**

`ios/PainelFinanceiro/Features/Dashboard/DashboardAggregator.swift`:

```swift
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
```

`ios/PainelFinanceiro/App/MonthFormat.swift`:

```swift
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
```

- [ ] **Step 4: Run and verify they pass**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardAggregatorTests -only-testing:PainelFinanceiroTests/MonthFormatTests | tail -30`
Expected: PASS, all tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Dashboard/DashboardAggregator.swift ios/PainelFinanceiro/App/MonthFormat.swift ios/PainelFinanceiroTests/DashboardAggregatorTests.swift ios/PainelFinanceiroTests/MonthFormatTests.swift
git commit -m "feat(ios): add DashboardAggregator and MonthFormat pure functions"
```

---

### Task 5: `MonthSwitcher`

**Files:**
- Create: `ios/PainelFinanceiro/App/MonthSwitcher.swift`

**Interfaces:**
- Consumes: `MonthFormat.label(for:)` (Task 4), `Color.appInk`/`.appTextPrimary`, `AppTypography.serif(size:)` (Spec 2).
- Produces: `struct MonthSwitcher: View { let month: String; let onPrevious: () -> Void; let onNext: () -> Void }`.

No unit test — pure SwiftUI view, verified by app build (its only logic, `MonthFormat.label`, is already tested in Task 4).

- [ ] **Step 1: Implement `MonthSwitcher`**

`ios/PainelFinanceiro/App/MonthSwitcher.swift`:

```swift
import SwiftUI

struct MonthSwitcher: View {
    let month: String
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(MonthFormat.label(for: month))
                .font(AppTypography.serif(size: 16))
                .foregroundStyle(Color.appTextPrimary)
            Spacer()
            Button(action: onNext) {
                Image(systemName: "chevron.right")
            }
        }
        .foregroundStyle(Color.appInk)
        .padding(.horizontal, 4)
    }
}
```

- [ ] **Step 2: Verify the app still builds**

Run: `xcodegen generate` from `ios/`, then
`xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20`
Expected: `BUILD SUCCEEDED`.

- [ ] **Step 3: Commit**

```bash
git add ios/PainelFinanceiro/App/MonthSwitcher.swift
git commit -m "feat(ios): add shared MonthSwitcher component"
```

---

### Task 6: `DashboardViewModel` + `DashboardView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Dashboard/DashboardViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Dashboard/DashboardView.swift`
- Test: `ios/PainelFinanceiroTests/DashboardViewModelTests.swift`

**Interfaces:**
- Consumes: `TransactionRepositoring`/`TransactionRepositoryMock` (Task 2), `DashboardRepositoring`/`DashboardRepositoryMock` (Task 3), `DashboardAggregator`/`DashboardSummary` (Task 4), `MonthSwitcher` (Task 5), `AuthErrorMapper` (Spec 1), `CategoryColors` (Task 1).
- Produces: `@MainActor @Observable final class DashboardViewModel`, `struct DashboardView: View`.

- [ ] **Step 1: Write the failing tests**

`ios/PainelFinanceiroTests/DashboardViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class DashboardViewModelTests: XCTestCase {
    private func makeTransaction(date: String, category: String, value: Double) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: date, description: "x", category: category, paymentMethod: "Pix", type: .variable, value: value, paid: false, createdBy: nil, createdAt: "")
    }

    func test_load_populatesSummaryIncomeAndTotals() async {
        let transactionMock = TransactionRepositoryMock()
        transactionMock.transactionsToReturn = [makeTransaction(date: "2026-08-05", category: "Alimentação", value: 100)]
        let dashboardMock = DashboardRepositoryMock()
        dashboardMock.incomeToReturn = 5000
        dashboardMock.totalCardInvoicesToReturn = 300
        dashboardMock.totalDebtsToReturn = 1200

        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)
        await viewModel.load()

        XCTAssertEqual(viewModel.income, 5000)
        XCTAssertEqual(viewModel.summary.totalSpent, 100)
        XCTAssertEqual(viewModel.totalInvoices, 300)
        XCTAssertEqual(viewModel.totalDebts, 1200)
        XCTAssertNil(viewModel.errorMessage)
    }

    func test_goToPreviousMonth_updatesMonthAndReloads() async {
        let transactionMock = TransactionRepositoryMock()
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)

        await viewModel.goToPreviousMonth()

        XCTAssertEqual(viewModel.month, "2026-07")
        XCTAssertFalse(transactionMock.fetchCalls.isEmpty)
    }

    func test_saveIncome_callsRepositoryWithParsedValue() async {
        let transactionMock = TransactionRepositoryMock()
        let dashboardMock = DashboardRepositoryMock()
        let viewModel = DashboardViewModel(householdId: UUID(), month: "2026-08", transactionRepository: transactionMock, dashboardRepository: dashboardMock)
        viewModel.setIncomeText("5000")

        await viewModel.saveIncome()

        XCTAssertEqual(dashboardMock.saveIncomeCalls.first?.income, 5000)
        XCTAssertEqual(dashboardMock.saveIncomeCalls.first?.month, "2026-08")
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardViewModelTests | tail -30`
Expected: FAIL — `DashboardViewModel` does not exist.

- [ ] **Step 3: Implement `DashboardViewModel` and `DashboardView`**

`ios/PainelFinanceiro/Features/Dashboard/DashboardViewModel.swift`:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class DashboardViewModel {
    private(set) var month: String
    var incomeText: String = ""
    private(set) var summary = DashboardSummary(totalSpent: 0, byCategory: [], last6: [])
    private(set) var totalInvoices: Double = 0
    private(set) var totalDebts: Double = 0
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let householdId: UUID
    private let transactionRepository: TransactionRepositoring
    private let dashboardRepository: DashboardRepositoring

    init(householdId: UUID, month: String, transactionRepository: TransactionRepositoring, dashboardRepository: DashboardRepositoring) {
        self.householdId = householdId
        self.month = month
        self.transactionRepository = transactionRepository
        self.dashboardRepository = dashboardRepository
    }

    var income: Double {
        Double(incomeText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    var balance: Double {
        income - summary.totalSpent
    }

    func setIncomeText(_ text: String) {
        incomeText = text
    }

    func goToPreviousMonth() async {
        month = DashboardAggregator.shiftMonth(month, by: -1)
        await load()
    }

    func goToNextMonth() async {
        month = DashboardAggregator.shiftMonth(month, by: 1)
        await load()
    }

    func load() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let currentMonth = month
        let nextMonth = DashboardAggregator.shiftMonth(currentMonth, by: 1)
        let rangeStartMonth = DashboardAggregator.shiftMonth(currentMonth, by: -5)
        do {
            let fetchedIncome = try await dashboardRepository.fetchIncome(householdId: householdId, month: currentMonth)
            incomeText = fetchedIncome > 0 ? String(fetchedIncome) : ""

            let monthTransactions = try await transactionRepository.fetchTransactions(
                householdId: householdId, from: "\(currentMonth)-01", to: "\(nextMonth)-01"
            )
            let rangeTransactions = try await transactionRepository.fetchTransactions(
                householdId: householdId, from: "\(rangeStartMonth)-01", to: "\(nextMonth)-01"
            )
            summary = DashboardAggregator.compute(monthTransactions: monthTransactions, rangeTransactions: rangeTransactions, month: currentMonth)

            totalInvoices = try await dashboardRepository.fetchTotalCardInvoices(householdId: householdId)
            totalDebts = try await dashboardRepository.fetchTotalDebts(householdId: householdId)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func saveIncome() async {
        do {
            try await dashboardRepository.saveIncome(householdId: householdId, month: month, income: income)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
```

`ios/PainelFinanceiro/Features/Dashboard/DashboardView.swift`:

```swift
import SwiftUI
import Charts

struct DashboardView: View {
    @State private var viewModel: DashboardViewModel

    init(householdId: UUID, transactionRepository: TransactionRepositoring, dashboardRepository: DashboardRepositoring) {
        _viewModel = State(initialValue: DashboardViewModel(
            householdId: householdId,
            month: MonthFormat.currentMonth(),
            transactionRepository: transactionRepository,
            dashboardRepository: dashboardRepository
        ))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                MonthSwitcher(
                    month: viewModel.month,
                    onPrevious: { Task { await viewModel.goToPreviousMonth() } },
                    onNext: { Task { await viewModel.goToNextMonth() } }
                )

                VStack(alignment: .leading, spacing: 8) {
                    Text("Renda do mês")
                        .font(.caption)
                        .foregroundStyle(Color.appOnInk.opacity(0.8))
                    TextField("0", text: Binding(
                        get: { viewModel.incomeText },
                        set: { viewModel.setIncomeText($0) }
                    ))
                    .keyboardType(.decimalPad)
                    .onSubmit { Task { await viewModel.saveIncome() } }

                    HStack {
                        Text("Saldo do mês").font(.caption)
                        Spacer()
                        Text(viewModel.balance, format: .currency(code: "BRL"))
                            .font(AppTypography.mono(.headline))
                    }
                }
                .padding(16)
                .background(Color.appInk)
                .foregroundStyle(Color.appOnInk)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    statCard(title: "Gastos do mês", value: viewModel.summary.totalSpent)
                    statCard(title: "Faturas de cartão", value: viewModel.totalInvoices)
                    statCard(title: "Total em dívidas", value: viewModel.totalDebts)
                }

                if !viewModel.summary.byCategory.isEmpty {
                    VStack(alignment: .leading) {
                        Text("Gastos por categoria").font(AppTypography.serif(size: 16))
                        Chart(Array(viewModel.summary.byCategory.enumerated()), id: \.offset) { index, item in
                            SectorMark(angle: .value("Valor", item.value))
                                .foregroundStyle(CategoryColors.color(at: index))
                        }
                        .frame(height: 180)
                    }
                    .modifier(CardContainer())
                }

                VStack(alignment: .leading) {
                    Text("Últimos 6 meses").font(AppTypography.serif(size: 16))
                    Chart(viewModel.summary.last6, id: \.month) { item in
                        BarMark(x: .value("Mês", MonthFormat.label(for: item.month)), y: .value("Total", item.value))
                            .foregroundStyle(Color.appInk)
                    }
                    .frame(height: 160)
                }
                .modifier(CardContainer())
            }
            .padding(16)
        }
        .background(Color.appPaper)
        .navigationTitle("Visão Geral")
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    private func statCard(title: String, value: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Color.appTextDim)
            Text(value, format: .currency(code: "BRL"))
                .font(AppTypography.mono(.title3))
                .foregroundStyle(Color.appTextPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(CardContainer())
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/DashboardViewModelTests | tail -30`
Expected: PASS, all 3 tests green. Also run the full build to confirm `DashboardView` (Swift Charts usage) compiles.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Dashboard/DashboardViewModel.swift ios/PainelFinanceiro/Features/Dashboard/DashboardView.swift ios/PainelFinanceiroTests/DashboardViewModelTests.swift
git commit -m "feat(ios): add DashboardViewModel and DashboardView with Swift Charts"
```

---

### Task 7: `TransactionFormViewModel` + `TransactionFormView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Transactions/TransactionFormViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Transactions/TransactionFormView.swift`
- Test: `ios/PainelFinanceiroTests/TransactionFormViewModelTests.swift`

**Interfaces:**
- Consumes: `TransactionRepositoring`/`TransactionRepositoryMock` (Task 2), `Transaction`/`TransactionConstants`/`TransactionType` (Task 1), `AuthErrorMapper` (Spec 1).
- Produces: `@MainActor @Observable final class TransactionFormViewModel { init(repository: TransactionRepositoring, householdId: UUID, userId: UUID, editing transaction: Transaction? = nil, defaultDate: String); var isEditing: Bool { get }; func save() async -> Bool }`, `struct TransactionFormView: View`.

- [ ] **Step 1: Write the failing tests**

`ios/PainelFinanceiroTests/TransactionFormViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class TransactionFormViewModelTests: XCTestCase {
    func test_save_createMode_success_callsCreateTransaction() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = "Mercado"
        viewModel.valueText = "150"

        let success = await viewModel.save()

        XCTAssertTrue(success)
        XCTAssertEqual(mock.createCalls.first?.description, "Mercado")
        XCTAssertEqual(mock.createCalls.first?.value, 150)
        XCTAssertTrue(mock.updateCalls.isEmpty)
    }

    func test_save_editMode_success_callsUpdateTransaction() async {
        let mock = TransactionRepositoryMock()
        let existing = Transaction(id: UUID(), householdId: UUID(), date: "2026-08-01", description: "Antigo", category: "Outros", paymentMethod: "Pix", type: .variable, value: 10, paid: false, createdBy: nil, createdAt: "")
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), editing: existing, defaultDate: "2026-08-01")
        viewModel.descriptionText = "Atualizado"
        viewModel.valueText = "200"

        let success = await viewModel.save()

        XCTAssertTrue(success)
        XCTAssertEqual(mock.updateCalls.first?.id, existing.id)
        XCTAssertEqual(mock.updateCalls.first?.description, "Atualizado")
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_save_blankDescription_doesNotCallRepositoryAndSetsError() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = ""
        viewModel.valueText = "100"

        let success = await viewModel.save()

        XCTAssertFalse(success)
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_save_invalidValue_doesNotCallRepositoryAndSetsError() async {
        let mock = TransactionRepositoryMock()
        let viewModel = TransactionFormViewModel(repository: mock, householdId: UUID(), userId: UUID(), defaultDate: "2026-08-01")
        viewModel.descriptionText = "Mercado"
        viewModel.valueText = "abc"

        let success = await viewModel.save()

        XCTAssertFalse(success)
        XCTAssertTrue(mock.createCalls.isEmpty)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionFormViewModelTests | tail -30`
Expected: FAIL — `TransactionFormViewModel` does not exist.

- [ ] **Step 3: Implement `TransactionFormViewModel` and `TransactionFormView`**

`ios/PainelFinanceiro/Features/Transactions/TransactionFormViewModel.swift`:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class TransactionFormViewModel {
    var date: String
    var descriptionText: String
    var category: String
    var paymentMethod: String
    var type: TransactionType
    var valueText: String
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let repository: TransactionRepositoring
    private let householdId: UUID
    private let userId: UUID
    private let editingId: UUID?

    init(repository: TransactionRepositoring, householdId: UUID, userId: UUID, editing transaction: Transaction? = nil, defaultDate: String) {
        self.repository = repository
        self.householdId = householdId
        self.userId = userId
        self.editingId = transaction?.id
        self.date = transaction?.date ?? defaultDate
        self.descriptionText = transaction?.description ?? ""
        self.category = transaction?.category ?? TransactionConstants.categories[0]
        self.paymentMethod = transaction?.paymentMethod ?? TransactionConstants.paymentMethods[0]
        self.type = transaction?.type ?? .variable
        self.valueText = transaction.map { String($0.value) } ?? ""
    }

    var isEditing: Bool {
        editingId != nil
    }

    func save() async -> Bool {
        guard !descriptionText.isEmpty else {
            errorMessage = "Preencha a descrição."
            return false
        }
        guard let value = Double(valueText.replacingOccurrences(of: ",", with: ".")), value > 0 else {
            errorMessage = "Informe um valor válido."
            return false
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            if let editingId {
                try await repository.updateTransaction(
                    id: editingId, date: date, description: descriptionText, category: category,
                    paymentMethod: paymentMethod, type: type, value: value
                )
            } else {
                _ = try await repository.createTransaction(
                    householdId: householdId, createdBy: userId, date: date, description: descriptionText,
                    category: category, paymentMethod: paymentMethod, type: type, value: value
                )
            }
            return true
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
            return false
        }
    }
}
```

`ios/PainelFinanceiro/Features/Transactions/TransactionFormView.swift`:

```swift
import SwiftUI

struct TransactionFormView: View {
    @State private var viewModel: TransactionFormViewModel
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void

    init(repository: TransactionRepositoring, householdId: UUID, userId: UUID, editing transaction: Transaction? = nil, defaultDate: String, onSaved: @escaping () -> Void) {
        _viewModel = State(initialValue: TransactionFormViewModel(
            repository: repository, householdId: householdId, userId: userId, editing: transaction, defaultDate: defaultDate
        ))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Data", selection: Binding(
                    get: { ISO8601DateFormatter().date(from: viewModel.date + "T00:00:00Z") ?? Date() },
                    set: { viewModel.date = String($0.formatted(.iso8601.year().month().day()).prefix(10)) }
                ), displayedComponents: .date)
                TextField("Descrição", text: $viewModel.descriptionText)
                Picker("Categoria", selection: $viewModel.category) {
                    ForEach(TransactionConstants.categories, id: \.self) { Text($0) }
                }
                Picker("Pagamento", selection: $viewModel.paymentMethod) {
                    ForEach(TransactionConstants.paymentMethods, id: \.self) { Text($0) }
                }
                Picker("Tipo", selection: $viewModel.type) {
                    ForEach(TransactionType.allCases, id: \.self) { Text($0.rawValue) }
                }
                TextField("Valor", text: $viewModel.valueText)
                    .keyboardType(.decimalPad)
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage).foregroundStyle(Color.appAlert)
                }
            }
            .navigationTitle(viewModel.isEditing ? "Editar lançamento" : "Novo lançamento")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        Task {
                            if await viewModel.save() {
                                onSaved()
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionFormViewModelTests | tail -30`
Expected: PASS, all 4 tests green. Also run the full build to confirm `TransactionFormView` compiles.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Transactions/TransactionFormViewModel.swift ios/PainelFinanceiro/Features/Transactions/TransactionFormView.swift ios/PainelFinanceiroTests/TransactionFormViewModelTests.swift
git commit -m "feat(ios): add TransactionFormViewModel and TransactionFormView for create/edit"
```

---

### Task 8: `TransactionsViewModel` + `TransactionsView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Transactions/TransactionsViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Transactions/TransactionsView.swift`
- Test: `ios/PainelFinanceiroTests/TransactionsViewModelTests.swift`

**Interfaces:**
- Consumes: `TransactionRepositoring`/`TransactionRepositoryMock` (Task 2), `Transaction` (Task 1), `DashboardAggregator.shiftMonth` (Task 4), `MonthSwitcher` (Task 5), `TransactionFormView` (Task 7), `AuthErrorMapper` (Spec 1).
- Produces: `@MainActor @Observable final class TransactionsViewModel { var filteredTransactions: [Transaction] { get } }`, `struct TransactionsView: View`.

- [ ] **Step 1: Write the failing tests**

`ios/PainelFinanceiroTests/TransactionsViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class TransactionsViewModelTests: XCTestCase {
    private func makeTransaction(description: String, category: String) -> Transaction {
        Transaction(id: UUID(), householdId: UUID(), date: "2026-08-01", description: description, category: category, paymentMethod: "Pix", type: .variable, value: 10, paid: false, createdBy: nil, createdAt: "")
    }

    func test_load_populatesTransactionsFromRepository() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)

        await viewModel.load()

        XCTAssertEqual(viewModel.transactions.count, 1)
        XCTAssertEqual(mock.fetchCalls.first?.from, "2026-08-01")
        XCTAssertEqual(mock.fetchCalls.first?.to, "2026-09-01")
    }

    func test_filteredTransactions_appliesSearchText() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação"), makeTransaction(description: "Aluguel", category: "Moradia")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        viewModel.searchText = "merc"

        XCTAssertEqual(viewModel.filteredTransactions.map(\.description), ["Mercado"])
    }

    func test_filteredTransactions_appliesCategoryFilter() async {
        let mock = TransactionRepositoryMock()
        mock.transactionsToReturn = [makeTransaction(description: "Mercado", category: "Alimentação"), makeTransaction(description: "Aluguel", category: "Moradia")]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        viewModel.categoryFilter = "Moradia"

        XCTAssertEqual(viewModel.filteredTransactions.map(\.description), ["Aluguel"])
    }

    func test_togglePaid_callsSetPaidAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.togglePaid(transaction)

        XCTAssertEqual(mock.setPaidCalls.first?.id, transaction.id)
        XCTAssertEqual(mock.setPaidCalls.first?.paid, true)
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }

    func test_delete_callsDeleteTransactionAndReloads() async {
        let mock = TransactionRepositoryMock()
        let transaction = makeTransaction(description: "Mercado", category: "Alimentação")
        mock.transactionsToReturn = [transaction]
        let viewModel = TransactionsViewModel(householdId: UUID(), month: "2026-08", repository: mock)
        await viewModel.load()

        await viewModel.delete(transaction)

        XCTAssertEqual(mock.deleteCalls, [transaction.id])
        XCTAssertEqual(mock.fetchCalls.count, 2)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionsViewModelTests | tail -30`
Expected: FAIL — `TransactionsViewModel` does not exist.

- [ ] **Step 3: Implement `TransactionsViewModel` and `TransactionsView`**

`ios/PainelFinanceiro/Features/Transactions/TransactionsViewModel.swift`:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class TransactionsViewModel {
    private(set) var month: String
    private(set) var transactions: [Transaction] = []
    var searchText: String = ""
    var categoryFilter: String?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let householdId: UUID
    private let repository: TransactionRepositoring

    init(householdId: UUID, month: String, repository: TransactionRepositoring) {
        self.householdId = householdId
        self.month = month
        self.repository = repository
    }

    var filteredTransactions: [Transaction] {
        transactions.filter { transaction in
            let matchesSearch = searchText.isEmpty || transaction.description.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = categoryFilter == nil || transaction.category == categoryFilter
            return matchesSearch && matchesCategory
        }
    }

    func load() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let nextMonth = DashboardAggregator.shiftMonth(month, by: 1)
            transactions = try await repository.fetchTransactions(householdId: householdId, from: "\(month)-01", to: "\(nextMonth)-01")
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func goToPreviousMonth() async {
        month = DashboardAggregator.shiftMonth(month, by: -1)
        await load()
    }

    func goToNextMonth() async {
        month = DashboardAggregator.shiftMonth(month, by: 1)
        await load()
    }

    func togglePaid(_ transaction: Transaction) async {
        do {
            try await repository.setPaid(id: transaction.id, paid: !transaction.paid)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }

    func delete(_ transaction: Transaction) async {
        do {
            try await repository.deleteTransaction(id: transaction.id)
            await load()
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
```

`ios/PainelFinanceiro/Features/Transactions/TransactionsView.swift`:

```swift
import SwiftUI

struct TransactionsView: View {
    @State private var viewModel: TransactionsViewModel
    @State private var showingForm = false
    @State private var editingTransaction: Transaction?
    let repository: TransactionRepositoring
    let householdId: UUID
    let userId: UUID

    init(householdId: UUID, userId: UUID, repository: TransactionRepositoring) {
        self.householdId = householdId
        self.userId = userId
        self.repository = repository
        _viewModel = State(initialValue: TransactionsViewModel(householdId: householdId, month: MonthFormat.currentMonth(), repository: repository))
    }

    var body: some View {
        VStack(spacing: 0) {
            MonthSwitcher(
                month: viewModel.month,
                onPrevious: { Task { await viewModel.goToPreviousMonth() } },
                onNext: { Task { await viewModel.goToNextMonth() } }
            )
            .padding(16)

            List {
                ForEach(viewModel.filteredTransactions) { transaction in
                    Button {
                        editingTransaction = transaction
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(transaction.description).foregroundStyle(Color.appTextPrimary)
                                Text(transaction.category).font(.caption).foregroundStyle(Color.appTextDim)
                            }
                            Spacer()
                            Text(transaction.value, format: .currency(code: "BRL"))
                                .font(AppTypography.mono(.body))
                                .foregroundStyle(transaction.paid ? Color.appOK : Color.appTextPrimary)
                        }
                    }
                    .swipeActions {
                        Button("Excluir", role: .destructive) {
                            Task { await viewModel.delete(transaction) }
                        }
                        Button(transaction.paid ? "Marcar não pago" : "Marcar pago") {
                            Task { await viewModel.togglePaid(transaction) }
                        }
                        .tint(Color.appOK)
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $viewModel.searchText, prompt: "Buscar lançamento")
            .refreshable { await viewModel.load() }
        }
        .background(Color.appPaper)
        .navigationTitle("Lançamentos")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingTransaction = nil
                    showingForm = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingForm) {
            TransactionFormView(repository: repository, householdId: householdId, userId: userId, defaultDate: "\(viewModel.month)-01") {
                Task { await viewModel.load() }
            }
        }
        .sheet(item: $editingTransaction) { transaction in
            TransactionFormView(repository: repository, householdId: householdId, userId: userId, editing: transaction, defaultDate: transaction.date) {
                Task { await viewModel.load() }
            }
        }
        .task { await viewModel.load() }
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/TransactionsViewModelTests | tail -30`
Expected: PASS, all 5 tests green. Also run the full build to confirm `TransactionsView` compiles.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Transactions/TransactionsViewModel.swift ios/PainelFinanceiro/Features/Transactions/TransactionsView.swift ios/PainelFinanceiroTests/TransactionsViewModelTests.swift
git commit -m "feat(ios): add TransactionsViewModel and TransactionsView with search/filter/swipe actions"
```

---

### Task 9: Wire Dashboard/Transações/Adicionar into `MainTabView`, thread `householdId` through `RootView`

**Files:**
- Modify: `ios/PainelFinanceiro/App/SessionRouter.swift` (`HouseholdStatus.exists` carries `householdId: UUID`)
- Modify: `ios/PainelFinanceiro/App/RootView.swift` (stores and passes the resolved `householdId`)
- Modify: `ios/PainelFinanceiro/App/MainTabView.swift` (real Dashboard/Transações tabs, "+" sheet uses `TransactionFormView`)
- Modify: `ios/PainelFinanceiroTests/SessionRouterTests.swift` (update for `HouseholdStatus.exists(householdId:)`)

**Interfaces:**
- Consumes: `DashboardView` (Task 6), `TransactionsView`/`TransactionFormView` (Tasks 7-8), `LiveTransactionRepository`/`LiveDashboardRepository` (Tasks 2-3).

This closes a gap Spec 2's final review flagged and deferred: `RootView` already fetches the user's `HouseholdMember` to decide routing, but discarded the household ID. Now that Dashboard/Transactions need it for every query, thread it through instead of re-fetching it downstream.

- [ ] **Step 1: Update `HouseholdStatus` to carry the household ID**

In `ios/PainelFinanceiro/App/SessionRouter.swift`, change:
```swift
enum HouseholdStatus: Equatable {
    case unknown
    case none
    case exists
}
```
to:
```swift
enum HouseholdStatus: Equatable {
    case unknown
    case none
    case exists(householdId: UUID)
}
```
Add `import Foundation` at the top of the file if it isn't already there (needed for `UUID`). `SessionRouter.destination(isAuthenticated:householdStatus:)`'s `switch` should still compile with `case .exists:` (Swift allows matching an enum case with an associated value while ignoring it) — leave that logic as-is, just confirm it still returns `.main` for `.exists` regardless of the payload.

- [ ] **Step 2: Update `SessionRouterTests` for the new shape**

In `ios/PainelFinanceiroTests/SessionRouterTests.swift`, every test that constructs `HouseholdStatus.exists` now needs a UUID argument, e.g. `HouseholdStatus.exists(householdId: UUID())`. Update all such call sites; the assertions themselves (which `RootDestination` case comes out) don't change.

- [ ] **Step 3: Run and verify `SessionRouterTests` still passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SessionRouterTests | tail -30`
Expected: PASS, all 4 tests green (adjusted for the new constructor shape).

- [ ] **Step 4: Update `RootView` to store and pass the household ID**

In `ios/PainelFinanceiro/App/RootView.swift`, find where `refreshHousehold()` sets `householdStatus = .exists` (or similar) after a successful `fetchMembership` call — change it to capture the `householdId` from the returned `HouseholdMember` and pass it: `householdStatus = .exists(householdId: membership.householdId)`. Find the `.main` case in the destination `switch` and change it from `MainTabView(authState: authState)` to pass the household ID and the current user's ID:

```swift
case .main:
    if case .exists(let householdId) = householdStatus, let userId = authState.currentUser?.id {
        MainTabView(authState: authState, householdId: householdId, userId: userId)
    } else {
        ProgressView()
    }
```
(The `else` branch is a defensive fallback that shouldn't be reachable given `SessionRouter` only returns `.main` when `householdStatus` is `.exists` and the user is authenticated — but SwiftUI requires the `switch`/`if` to be exhaustive, so handle it gracefully rather than force-unwrapping.)

- [ ] **Step 5: Wire real tabs into `MainTabView`**

In `ios/PainelFinanceiro/App/MainTabView.swift`:
1. Add `let householdId: UUID` and `let userId: UUID` to the view's stored properties (alongside the existing `authState`).
2. Add `private let transactionRepository: TransactionRepositoring = LiveTransactionRepository()` and `private let dashboardRepository: DashboardRepositoring = LiveDashboardRepository()`.
3. Replace the Visão Geral tab's `PlaceholderScreen(title: "Visão Geral", ...)` with:
   ```swift
   NavigationStack {
       DashboardView(householdId: householdId, transactionRepository: transactionRepository, dashboardRepository: dashboardRepository)
   }
   ```
4. Replace the Lançamentos tab's `PlaceholderScreen(title: "Lançamentos", ...)` with:
   ```swift
   NavigationStack {
       TransactionsView(householdId: householdId, userId: userId, repository: transactionRepository)
   }
   ```
5. Replace the `.sheet(isPresented: $showAddSheet) { ... PlaceholderScreen ... }` content with:
   ```swift
   .sheet(isPresented: $showAddSheet) {
       TransactionFormView(repository: transactionRepository, householdId: householdId, userId: userId, defaultDate: "\(MonthFormat.currentMonth())-01") {}
   }
   ```
   (The Adicionar sheet's own `NavigationStack`/toolbar Cancel/Save already live inside `TransactionFormView` itself — Task 7 built it as a self-contained `NavigationStack`, so don't wrap it in another one here, unlike the Dashboard/Lançamentos tabs above which need their own `NavigationStack` since `DashboardView`/`TransactionsView` are not self-navigating.)
6. Leave the Contas and Perfil tabs exactly as they are (`PlaceholderScreen`, plus the Perfil tab's existing "Sair" button from Spec 2's fix wave) — those come in Specs 4/7.

- [ ] **Step 6: Run the full build and test suite**

Run: `xcodegen generate` from `ios/`, then:
```bash
xcodebuild build -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20
xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -50
```
Expected: `BUILD SUCCEEDED`; full suite (all of Specs 1-2 plus this spec's Tasks 1-9) passes with 0 failures.

- [ ] **Step 7: Manual verification**

Same limitation as Specs 1-2: this can't be exercised without a real Supabase project's credentials in `ios/Config/Secrets.xcconfig`. Document (don't skip) the steps for later: sign in → land on Dashboard with real income/transaction data for the current month → switch months with the chevrons and confirm data changes → go to Lançamentos, create a transaction, confirm it appears and Dashboard reflects it after a pull-to-refresh → swipe to delete a transaction → tap a transaction to edit it → tap the "+" tab, confirm it opens the same creation form, save, and confirm it appears in Lançamentos after a refresh.

- [ ] **Step 8: Commit**

```bash
git add ios/PainelFinanceiro/App/SessionRouter.swift ios/PainelFinanceiro/App/RootView.swift ios/PainelFinanceiro/App/MainTabView.swift ios/PainelFinanceiroTests/SessionRouterTests.swift
git commit -m "feat(ios): wire Dashboard/Transações/Adicionar into MainTabView, thread householdId through RootView"
```

---

## Self-Review Notes

- **Spec coverage:** Dashboard (income editor, 4 stat cards, category pie chart, 6-month bar chart, month switcher) ✓ (Tasks 3/4/5/6), Transactions (list/create/edit/delete/toggle-paid/search/filter) ✓ (Tasks 2/7/8), "+" tab closes the loop from Spec 2 ✓ (Task 9), `CAT_COLORS` ported ✓ (Task 1), out-of-scope items (Cards/Debts CRUD, custom saldo gauge, extra filters) correctly left untouched.
- **Placeholder scan:** none — every step has concrete code or an exact shell command.
- **Type consistency:** `Transaction`/`TransactionType`/`TransactionConstants` (Task 1) used identically in Tasks 2, 6, 7, 8. `TransactionRepositoring`/`DashboardRepositoring` (Tasks 2-3) method signatures match between protocol, live implementation, mock, and every consumer (Tasks 6-8). `DashboardAggregator.shiftMonth`/`DashboardSummary`/`CategoryTotal`/`MonthTotal` (Task 4) match usage in Tasks 6 and 8 exactly. `HouseholdStatus.exists(householdId:)` (Task 9) is the one breaking change to Spec 2 code — scoped narrowly to `SessionRouter.swift`/`RootView.swift`/`SessionRouterTests.swift`, with `MainTabView`'s own signature change handled in the same task.

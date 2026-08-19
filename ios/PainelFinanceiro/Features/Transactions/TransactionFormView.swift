import SwiftUI

struct TransactionFormView: View {
    @State private var viewModel: TransactionFormViewModel
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void

    /// The `date` string round-trips through UTC (`ISO8601DateFormatter()` / `.iso8601`), but
    /// SwiftUI's `DatePicker` renders/interprets its bound `Date` using the environment calendar,
    /// which defaults to the device's local time zone. Forcing this calendar to UTC keeps the
    /// displayed day in sync with the UTC-based string conversions below, regardless of the
    /// device's local time zone (e.g. Brazil, UTC-3).
    private static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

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
                .environment(\.calendar, Self.utcCalendar)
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

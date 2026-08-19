import SwiftUI

struct TransactionsView: View {
    @State private var viewModel: TransactionsViewModel
    @State private var showingForm = false
    @State private var editingTransaction: Transaction?
    let repository: TransactionRepositoring
    let householdId: UUID
    let userId: UUID
    /// Changes whenever a transaction is created from the "+" tab, so this screen reloads.
    let refreshToken: UUID

    init(householdId: UUID, userId: UUID, refreshToken: UUID, repository: TransactionRepositoring) {
        self.householdId = householdId
        self.userId = userId
        self.refreshToken = refreshToken
        self.repository = repository
        _viewModel = State(initialValue: TransactionsViewModel(householdId: householdId, month: MonthFormat.currentMonth(), repository: repository))
    }

    /// Today when the user is browsing the current month, otherwise the 1st of
    /// the month on screen — "today" would fall outside any other month.
    /// Compared on `today()`'s own month prefix so the default date is always
    /// inside the displayed month, even at a UTC month boundary.
    private var defaultDateForDisplayedMonth: String {
        let today = MonthFormat.today()
        return today.hasPrefix("\(viewModel.month)-") ? today : "\(viewModel.month)-01"
    }

    var body: some View {
        VStack(spacing: 0) {
            MonthSwitcher(
                month: viewModel.month,
                onPrevious: { Task { await viewModel.goToPreviousMonth() } },
                onNext: { Task { await viewModel.goToNextMonth() } }
            )
            .padding(16)

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.appAlert)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }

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
            .overlay {
                if viewModel.isLoading && viewModel.transactions.isEmpty {
                    ProgressView()
                }
            }
        }
        .background(Color.appPaper)
        .navigationTitle("Lançamentos")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Todas") { viewModel.categoryFilter = nil }
                    Divider()
                    ForEach(TransactionConstants.categories, id: \.self) { category in
                        Button(category) { viewModel.categoryFilter = category }
                    }
                } label: {
                    Image(systemName: viewModel.categoryFilter == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
                .accessibilityLabel("Filtrar por categoria")
            }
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
            TransactionFormView(repository: repository, householdId: householdId, userId: userId, defaultDate: defaultDateForDisplayedMonth) {
                Task { await viewModel.load() }
            }
        }
        .sheet(item: $editingTransaction) { transaction in
            TransactionFormView(repository: repository, householdId: householdId, userId: userId, editing: transaction, defaultDate: transaction.date) {
                Task { await viewModel.load() }
            }
        }
        .task(id: refreshToken) { await viewModel.load() }
    }
}

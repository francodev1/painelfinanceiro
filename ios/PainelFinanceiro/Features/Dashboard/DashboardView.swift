import SwiftUI
import Charts

struct DashboardView: View {
    @State private var viewModel: DashboardViewModel
    @FocusState private var isIncomeFieldFocused: Bool
    /// Changes whenever a transaction is created from the "+" tab, so this screen reloads.
    let refreshToken: UUID

    init(householdId: UUID, refreshToken: UUID, transactionRepository: TransactionRepositoring, dashboardRepository: DashboardRepositoring) {
        self.refreshToken = refreshToken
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

                if viewModel.isLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Carregando…").font(.caption).foregroundStyle(Color.appTextDim)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(Color.appAlert)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Renda do mês")
                        .font(.caption)
                        .foregroundStyle(Color.appOnInk.opacity(0.8))
                    TextField("0", text: Binding(
                        get: { viewModel.incomeText },
                        set: { viewModel.setIncomeText($0) }
                    ))
                    .keyboardType(.decimalPad)
                    .focused($isIncomeFieldFocused)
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
                        Chart(viewModel.summary.byCategory, id: \.name) { item in
                            SectorMark(angle: .value("Valor", item.value))
                                .foregroundStyle(by: .value("Categoria", item.name))
                        }
                        .chartForegroundStyleScale(
                            domain: viewModel.summary.byCategory.map(\.name),
                            range: viewModel.summary.byCategory.indices.map { CategoryColors.color(at: $0) }
                        )
                        .frame(height: 180)
                    }
                    .modifier(CardContainer())
                }

                VStack(alignment: .leading) {
                    Text("Últimos 6 meses").font(AppTypography.serif(size: 16))
                    Chart(viewModel.summary.last6, id: \.month) { item in
                        BarMark(x: .value("Mês", MonthFormat.shortLabel(for: item.month)), y: .value("Total", item.value))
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
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Concluído") { isIncomeFieldFocused = false }
            }
        }
        .onChange(of: isIncomeFieldFocused) { wasFocused, isFocused in
            if wasFocused && !isFocused {
                Task { await viewModel.saveIncome() }
            }
        }
        .task(id: refreshToken) { await viewModel.load() }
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

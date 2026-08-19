import SwiftUI

struct MainTabView: View {
    let authState: AuthState
    let householdId: UUID
    let userId: UUID
    @State private var selection: TabSelection = .dashboard
    @State private var showAddSheet = false
    /// Regenerated after the "+" tab saves a transaction, forcing the Dashboard
    /// and Transactions tabs to reload rather than showing stale data.
    @State private var transactionsRefreshToken = UUID()
    private let transactionRepository: TransactionRepositoring = LiveTransactionRepository()
    private let dashboardRepository: DashboardRepositoring = LiveDashboardRepository()

    var body: some View {
        TabView(selection: Binding(
            get: { selection },
            set: { tapped in
                let result = AddTabRouter.handle(current: selection, tapped: tapped)
                selection = result.selection
                if result.showAddSheet {
                    showAddSheet = true
                }
            }
        )) {
            NavigationStack {
                DashboardView(householdId: householdId, refreshToken: transactionsRefreshToken, transactionRepository: transactionRepository, dashboardRepository: dashboardRepository)
            }
            .tabItem { Label("Visão Geral", systemImage: "chart.pie") }
            .tag(TabSelection.dashboard)

            NavigationStack {
                TransactionsView(householdId: householdId, userId: userId, refreshToken: transactionsRefreshToken, repository: transactionRepository)
            }
            .tabItem { Label("Lançamentos", systemImage: "list.bullet") }
            .tag(TabSelection.transactions)

            NavigationStack {
                PlaceholderScreen(title: "Adicionar", systemImage: "plus.circle")
            }
            .tabItem { Label("Adicionar", systemImage: "plus.circle.fill") }
            .tag(TabSelection.add)

            NavigationStack {
                PlaceholderScreen(title: "Contas", systemImage: "creditcard")
            }
            .tabItem { Label("Contas", systemImage: "creditcard") }
            .tag(TabSelection.accounts)

            NavigationStack {
                PlaceholderScreen(title: "Perfil", systemImage: "person.circle")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Sair") {
                                Task { try? await authState.signOut() }
                            }
                        }
                    }
            }
            .tabItem { Label("Perfil", systemImage: "person.circle") }
            .tag(TabSelection.profile)
        }
        .tint(Color.appInk)
        .sheet(isPresented: $showAddSheet) {
            TransactionFormView(repository: transactionRepository, householdId: householdId, userId: userId, defaultDate: "\(MonthFormat.currentMonth())-01") {
                transactionsRefreshToken = UUID()
            }
        }
    }
}

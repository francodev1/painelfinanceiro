import SwiftUI

struct MainTabView: View {
    let authState: AuthState
    @State private var selection: TabSelection = .dashboard
    @State private var showAddSheet = false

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
                PlaceholderScreen(title: "Visão Geral", systemImage: "chart.pie")
            }
            .tabItem { Label("Visão Geral", systemImage: "chart.pie") }
            .tag(TabSelection.dashboard)

            NavigationStack {
                PlaceholderScreen(title: "Lançamentos", systemImage: "list.bullet")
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
            NavigationStack {
                PlaceholderScreen(title: "Adicionar", systemImage: "plus.circle")
            }
        }
    }
}

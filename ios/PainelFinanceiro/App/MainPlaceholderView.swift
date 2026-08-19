import SwiftUI

struct MainPlaceholderView: View {
    let authState: AuthState

    var body: some View {
        VStack(spacing: 16) {
            Text("Painel Financeiro").font(.title)
            Text("App principal chega no Spec 2/3.").foregroundStyle(.secondary)
            Button("Sair") {
                Task { try? await authState.signOut() }
            }
        }
        .padding()
    }
}

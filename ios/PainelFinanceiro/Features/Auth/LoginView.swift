import SwiftUI

struct LoginView: View {
    @State private var viewModel: LoginViewModel

    init(authService: AuthServicing) {
        _viewModel = State(initialValue: LoginViewModel(authService: authService))
    }

    var body: some View {
        Form {
            Section {
                TextField("E-mail", text: $viewModel.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Senha", text: $viewModel.password)
                    .textContentType(.password)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button {
                Task { await viewModel.signIn() }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Entrar")
                }
            }
            .disabled(viewModel.isLoading || viewModel.email.isEmpty || viewModel.password.isEmpty)
        }
        .navigationTitle("Entrar")
    }
}

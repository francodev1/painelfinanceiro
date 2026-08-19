import SwiftUI

struct SignUpView: View {
    @State private var viewModel: SignUpViewModel

    init(authService: AuthServicing) {
        _viewModel = State(initialValue: SignUpViewModel(authService: authService))
    }

    var body: some View {
        Form {
            Section {
                TextField("E-mail", text: $viewModel.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Senha", text: $viewModel.password)
                    .textContentType(.newPassword)
                SecureField("Confirmar senha", text: $viewModel.confirmPassword)
                    .textContentType(.newPassword)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            if let infoMessage = viewModel.infoMessage {
                Text(infoMessage).foregroundStyle(.blue)
            }
            Button {
                Task { await viewModel.signUp() }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Criar conta")
                }
            }
            .disabled(viewModel.isLoading || viewModel.email.isEmpty || viewModel.password.isEmpty)
        }
        .navigationTitle("Criar conta")
    }
}

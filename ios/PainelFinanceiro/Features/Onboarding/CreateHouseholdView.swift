import SwiftUI

struct CreateHouseholdView: View {
    @State private var viewModel: CreateHouseholdViewModel
    var onSuccess: (Household) -> Void

    init(repository: HouseholdRepositoring, ownerID: UUID, onSuccess: @escaping (Household) -> Void) {
        _viewModel = State(initialValue: CreateHouseholdViewModel(repository: repository, ownerID: ownerID))
        self.onSuccess = onSuccess
    }

    var body: some View {
        Form {
            Section("Nome da família") {
                TextField("Ex: Família Franco", text: $viewModel.name)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button {
                Task {
                    if let household = await viewModel.create() {
                        onSuccess(household)
                    }
                }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Criar família")
                }
            }
            .disabled(viewModel.isLoading)
        }
        .navigationTitle("Bem-vindo")
    }
}

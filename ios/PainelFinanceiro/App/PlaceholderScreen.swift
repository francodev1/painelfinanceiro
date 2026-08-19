import SwiftUI

struct PlaceholderScreen: View {
    let title: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 40))
                .foregroundStyle(Color.appTextDim)
            Text(title)
                .font(AppTypography.serif(size: 20))
                .foregroundStyle(Color.appTextPrimary)
            Text("Em breve")
                .font(.subheadline)
                .foregroundStyle(Color.appTextDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appPaper)
        .navigationTitle(title)
    }
}

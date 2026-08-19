import SwiftUI

struct MonthSwitcher: View {
    let month: String
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(MonthFormat.label(for: month))
                .font(AppTypography.serif(size: 16))
                .foregroundStyle(Color.appTextPrimary)
            Spacer()
            Button(action: onNext) {
                Image(systemName: "chevron.right")
            }
        }
        .foregroundStyle(Color.appInk)
        .padding(.horizontal, 4)
    }
}

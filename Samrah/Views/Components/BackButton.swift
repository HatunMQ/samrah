import SwiftUI

// Shared back button: an arrow at the top of the screen.
// It sits on the right because the app reads from right to left.
struct BackButton: View {
    /// Tells VoiceOver users where the button takes them
    let hint: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.backward")
                .font(.samrahButton)
                .foregroundStyle(Color.samrahText)
                .padding(12)
                .frame(minWidth: 46, minHeight: 46)
                .glassEffect(.regular.tint(.samrahPurpleButton).interactive(),
                             in: .rect(cornerRadius: 19))
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel("رجوع")
        .accessibilityHint(hint)
    }
}

#Preview {
    BackButton(hint: "يرجعك للصفحة الرئيسية") { }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.samrahBackground)
        .environment(\.layoutDirection, .rightToLeft)
}

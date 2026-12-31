import SwiftUI

struct LeaveButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("مغادرة")
                // Scales with the user's text size setting
                .font(.samrahSmallButton)                .foregroundStyle(Color.samrahText)
                // Padding lets the button grow with its text
                .padding(.horizontal, 23)
                .padding(.vertical, 12)
                // Minimum height, not a fixed one
                .frame(minHeight: 45)
                .glassEffect(.regular.tint(.samrahPurpleButton).interactive(),
                             in: .rect(cornerRadius: 19))
        }
        .buttonStyle(.plain)
        .accessibilityHint("يسألك قبل ما تطلع من الجلسة")
    }
}

#Preview("Default") {
    LeaveButton { }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.samrahBackground)
}

#Preview("Large Text") {
    LeaveButton { }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.samrahBackground)
        .dynamicTypeSize(.accessibility3)
}

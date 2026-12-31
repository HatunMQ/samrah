import SwiftUI

// Shared message card: title, text, and one or more buttons
struct SamrahDialog<Buttons: View>: View {
    let title: String
    let message: String
    @ViewBuilder let buttons: Buttons

    var body: some View {
        // Scrolls only when the text gets too large to fit
        ScrollView {
            VStack(spacing: 24) {
                Text(title)
                    .font(.samrahTitle)
                    .foregroundStyle(Color.samrahText)
                    .accessibilityAddTraits(.isHeader)
                    .voiceOverStartsHere()

                Text(message)
                    .font(.samrahBody)
                    .foregroundStyle(Color.samrahSecondaryText)
                    .gatheredText()

                VStack(spacing: 12) {
                    buttons
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 25)
            .padding(.vertical, 32)
            .frame(maxWidth: .infinity)
            .background(Color.samrahPanel, in: .rect(cornerRadius: 40))
            .padding(.horizontal, 11)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.samrahBackground)
    }
}

#Preview {
    SamrahDialog(title: "بتطلع من الجلسة؟",
                 message: "إذا طلعت ما تقدر ترجع لنفس الجولة") {
        Button("أرجع للجلسة") { }
            .buttonStyle(.gold)
        Button("تأكيد المغادرة") { }
            .buttonStyle(.purple)
    }
    .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    SamrahDialog(title: "بتطلع من الجلسة؟",
                 message: "إذا طلعت ما تقدر ترجع لنفس الجولة") {
        Button("أرجع للجلسة") { }
            .buttonStyle(.gold)
        Button("تأكيد المغادرة") { }
            .buttonStyle(.purple)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .dynamicTypeSize(.accessibility3)
}

import SwiftUI

// Shows the code in separate boxes, with one invisible text field on top for typing
struct CodeInputView: View {
    @Binding var code: String
    let length: Int

    @FocusState.Binding var isFocused: Bool

    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .title) private var boxMaxWidth: CGFloat = 70

    var body: some View {
        HStack(spacing: 12) {
            ForEach(0..<length, id: \.self) { index in
                Text(digit(at: index))
                    .font(.samrahCodeDigit)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.vertical, 12)
                    // Shrinks on small screens, grows with large text
                    .frame(maxWidth: boxMaxWidth, minHeight: 82)
                    .background(Color.samrahField, in: .rect(cornerRadius: 17))
                    .overlay {
                        RoundedRectangle(cornerRadius: 17)
                            .strokeBorder(.white.opacity(0.35), lineWidth: 2)
                    }
            }
        }
        // VoiceOver reads the text field instead of the boxes
        .accessibilityHidden(true)
        .overlay {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .focused($isFocused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("كود الجلسة، \(length) أرقام")
        }
        // Digits always run left to right, even in Arabic
        .environment(\.layoutDirection, .leftToRight)
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
    }

    // Returns a space for empty boxes so all boxes keep the same height
    private func digit(at index: Int) -> String {
        let digits = Array(code)
        return index < digits.count ? String(digits[index]) : " "
    }

}

#Preview {
    @Previewable @State var code = "482"
    @Previewable @FocusState var isFocused: Bool

    CodeInputView(code: $code, length: 4, isFocused: $isFocused)
        .foregroundStyle(Color.samrahText)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.samrahPanel)
}

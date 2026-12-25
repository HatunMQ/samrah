import SwiftUI

// Main button style. Use .buttonStyle(.gold) or .buttonStyle(.purple)
struct SamrahButtonStyle: ButtonStyle {
    let color: Color
    let darkColor: Color
    let textColor: Color

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.samrahButton)
            .foregroundStyle(textColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 57)
            .glassEffect(.clear.interactive(), in: .rect(cornerRadius: 19))
            // Gradient behind the glass
            .background(
                LinearGradient(colors: [color, darkColor], startPoint: .top, endPoint: .bottom)
                    .opacity(0.9),
                in: .rect(cornerRadius: 19)
            )
            .opacity(isEnabled ? 1 : 0.45)
    }
}

extension ButtonStyle where Self == SamrahButtonStyle {
    static var gold: SamrahButtonStyle {
        SamrahButtonStyle(color: .samrahGoldButton,
                          darkColor: .samrahGoldButtonDark,
                          textColor: .samrahButtonText)
    }

    static var purple: SamrahButtonStyle {
        SamrahButtonStyle(color: .samrahPurpleButton,
                          darkColor: .samrahPurpleButtonDark,
                          textColor: .samrahText)
    }
}

#Preview {
    VStack(spacing: 12) {
        Button("سوّ جلسة") { }
            .buttonStyle(.gold)
        Button("ادخل جلسة") { }
            .buttonStyle(.purple)
        Button("زر مقفل") { }
            .buttonStyle(.gold)
            .disabled(true)
    }
    .padding(.horizontal, 26)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
}

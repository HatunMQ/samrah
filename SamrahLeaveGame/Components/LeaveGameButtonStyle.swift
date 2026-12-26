import SwiftUI
struct LeaveGameButtonStyle: ButtonStyle {
    var primary = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isEnabled) private var enabled

    private let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
    private let honey = Color(red: 1, green: 0.78, blue: 0.32)
    private let navy = Color(red: 0.06, green: 0.05, blue: 0.16)

    func makeBody(configuration: Configuration) -> some View {
        let label = configuration.label
            .font(.headline.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(primary ? navy : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(shape)

        let colors = primary
            ? [Color(red: 1, green: 0.91, blue: 0.65), Color(red: 0.93, green: 0.71, blue: 0.26)]
            : [Color(red: 0.33, green: 0.33, blue: 0.52), Color(red: 0.2, green: 0.2, blue: 0.37)]
        return label
            .background {
                if !reduceTransparency {
                    shape.fill(.ultraThinMaterial)
                }
                shape.fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    .opacity(reduceTransparency ? 1 : 0.97)
            }
            .overlay(shape.strokeBorder(LinearGradient(
                colors: [.white.opacity(0.84), .white.opacity(0.32)],
                startPoint: .top, endPoint: .bottom), lineWidth: contrast == .increased ? 2 : 1))
            .shadow(color: .black.opacity(0.16), radius: 6, y: 4)
            .opacity(!enabled ? 0.66 : configuration.isPressed ? 0.81 : 1)
    }
}

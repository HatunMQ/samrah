import SwiftUI

@MainActor
struct LeaveGameView: View {
    @StateObject private var model: LeaveGameViewModel
    @AccessibilityFocusState private var titleFocused: Bool
    @AppStorage("vibrationEnabled") private var vibration = true
    let onReturnToGame: () -> Void
    let onReturnHome: () -> Void

    init(context: LeaveContext, completed: Bool = false, departed: String? = nil, service: any LeaveGameService,
         onReturnToGame: @escaping () -> Void, onReturnHome: @escaping () -> Void) {
        _model = StateObject(wrappedValue: LeaveGameViewModel(
            context: context, departed: departed, service: service, completed: completed))
        self.onReturnToGame = onReturnToGame
        self.onReturnHome = onReturnHome
    }

    private func primary() {
        guard !model.busy else { return }
        if model.screen == .success { onReturnHome() }
        else { onReturnToGame() }
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    Text(model.copy.title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($titleFocused)
                    Text(model.copy.detail)
                        .font(.body)
                        .foregroundStyle(LeaveGameTheme.detail)
                        .lineSpacing(6)
                        .frame(minHeight: model.screen == .success ? 137 : 80)
                        .padding(.vertical, 18)
                    VStack(spacing: 12) {
                        Button(model.copy.primary, action: primary)
                            .buttonStyle(LeaveGameButtonStyle(primary: true))
                        if let label = model.copy.secondary {
                            Button(model.busy ? "جارٍ التنفيذ…" : label) {
                                model.secondary(vibrate: vibration)
                            }
                            .buttonStyle(LeaveGameButtonStyle())
                        }
                    }
                    .disabled(model.busy)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(.horizontal, 25)
                .padding(.top, 30)
                .padding(.bottom, 20)
                .frame(maxWidth: 500)
                .background(LeaveGameTheme.panel, in: RoundedRectangle(cornerRadius: 32))
                .padding(10)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .id(model.screen)
            .task(id: model.screen) {
                await Task.yield()
                titleFocused = true
            }
        }
        .background(LeaveGameTheme.night.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled()
        .accessibilityAction(.escape) { primary() }
        .alert("تعذّرت المغادرة", isPresented: $model.failed) {
            Button("حسنًا", role: .cancel) {}
        } message: {
            Text("تأكد من اتصالك وحاول مرة ثانية.")
        }
    }
}

#Preview("مغادرة لاعب") {
    LeaveGameView(context: .player, service: DemoLeaveService(),
                  onReturnToGame: {}, onReturnHome: {})
}

#Preview("تسليم الجلسة") {
    LeaveGameView(context: .host(successor: LeavePlayer(id: "2", name: "نورة")),
                  service: DemoLeaveService(), onReturnToGame: {}, onReturnHome: {})
}

#Preview("طلعت من الجلسة") {
    LeaveGameView(context: .player, completed: true, service: DemoLeaveService(),
                  onReturnToGame: {}, onReturnHome: {})
}

#Preview("بدر غادر الجلسة") {
    LeaveGameView(context: .player, departed: "بدر", service: DemoLeaveService(),
                  onReturnToGame: {}, onReturnHome: {})
}

#Preview("إقفال الجلسة") {
    LeaveGameView(context: .soleHost, service: DemoLeaveService(),
                  onReturnToGame: {}, onReturnHome: {})
}

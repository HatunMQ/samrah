import SwiftUI
import WebKit

// MARK: - Coffee Animation

private struct CoffeeAnimation: UIViewRepresentable {

    var onReady: () -> Void

    func makeCoordinator() -> Coordinator {

        Coordinator(onReady: onReady)
    }

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        configuration.defaultWebpagePreferences
            .allowsContentJavaScript = false

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.navigationDelegate = context.coordinator

        webView.isOpaque = false

        webView.backgroundColor = .clear

        webView.scrollView.backgroundColor = .clear

        webView.scrollView.isScrollEnabled = false

        webView.scrollView.bounces = false

        webView.scrollView.contentInsetAdjustmentBehavior = .never

        webView.isUserInteractionEnabled = false

        if let url = Bundle.main.url(
            forResource: "Splash",
            withExtension: "html"
        ) {

            webView.loadFileURL(
                url,
                allowingReadAccessTo: url
            )
        }

        return webView
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {
    }

    // MARK: - Animation Coordinator

    class Coordinator: NSObject, WKNavigationDelegate {

        let onReady: () -> Void

        init(onReady: @escaping () -> Void) {

            self.onReady = onReady
        }

        func webView(
            _ webView: WKWebView,
            didFinish navigation: WKNavigation!
        ) {

            onReady()
        }
    }
}

// MARK: - Splash View

struct SplashView: View {

    @EnvironmentObject private var model: SamrahViewModel

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @Environment(\.accessibilityVoiceOverEnabled)
    private var voiceOver

    @State private var animationReady = false

    @State private var showFinalLogo = false

    // MARK: - Body

    var body: some View {

        ZStack {

            // Background

            Color(rgb: 0x191834)
                .ignoresSafeArea()

            // Final Logo

            if reduceMotion || voiceOver || showFinalLogo {

                Pixel("Logo")
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 12)
                    .accessibilityHidden(true)

            } else {

                // Animated Splash

                CoffeeAnimation {

                    animationReady = true

                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())

        // MARK: - Accessibility

        .accessibilityElement(children: .ignore)
        .accessibilityLabel("سمرة")
        .accessibilityHint("تخطي المقدمة")
        .accessibilityAddTraits(.isButton)

        // MARK: - Skip Splash

        .onTapGesture {

            goToNextScreen()
        }

        .accessibilityAction {

            goToNextScreen()
        }

        // MARK: - Animation Timing

        .task(id: animationReady) {

            do {

                if reduceMotion || voiceOver {

                    try await Task.sleep(
                        for: .seconds(2)
                    )

                    goToNextScreen()

                } else if animationReady {

                    // Play coffee animation

                    try await Task.sleep(
                        for: .seconds(5.4)
                    )

                    // Show complete Samrah logo

                    showFinalLogo = true

                    // Keep the logo visible

                    try await Task.sleep(
                        for: .seconds(1.8)
                    )

                    goToNextScreen()

                } else {

                    // Fallback if HTML fails to load

                    try await Task.sleep(
                        for: .seconds(4)
                    )

                    showFinalLogo = true

                    try await Task.sleep(
                        for: .seconds(2)
                    )

                    goToNextScreen()
                }

            } catch {

                return
            }
        }
    }

    // MARK: - Navigation

    private func goToNextScreen() {

        guard model.screen == .splash else {
            return
        }

        model.advance()
    }
}

// MARK: - Preview

#Preview {

    SplashView()
        .environmentObject(SamrahViewModel())
        .preferredColorScheme(.dark)
}

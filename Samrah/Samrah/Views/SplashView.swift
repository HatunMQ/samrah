import SwiftUI
import WebKit
//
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

    let onFinished: () -> Void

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

            Color.samrahSplash
                .ignoresSafeArea()

            // Final Logo

            if reduceMotion || voiceOver || showFinalLogo {

                Image(decorative: "samrah_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 12)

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

            onFinished()
        }

        .accessibilityAction {

            onFinished()
        }

        // MARK: - Animation Timing

        .task(id: animationReady) {

            do {

                if reduceMotion || voiceOver {

                    try await Task.sleep(
                        for: .seconds(2)
                    )

                    onFinished()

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

                    onFinished()

                } else {

                    // Fallback if HTML fails to load

                    try await Task.sleep(
                        for: .seconds(4)
                    )

                    showFinalLogo = true

                    try await Task.sleep(
                        for: .seconds(2)
                    )

                    onFinished()
                }

            } catch {

                return
            }
        }
    }
}

// MARK: - Preview

#Preview {

    SplashView(onFinished: { })
}

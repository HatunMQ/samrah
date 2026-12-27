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

    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @Environment(\.accessibilityVoiceOverEnabled)
    private var voiceOver

    @State private var animationReady = false

    // MARK: - Body

    var body: some View {

        ZStack {

            // Background

            Color.samrahSplash
                .ignoresSafeArea()

            // Animated Splash. Shows a still picture when Reduce Motion is on.

            CoffeeAnimation {

                animationReady = true

            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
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

                } else if animationReady {

                    // Ends while the name is still on the screen

                    try await Task.sleep(
                        for: .seconds(5.6)
                    )

                } else {

                    // Moves on if the animation fails to load

                    try await Task.sleep(
                        for: .seconds(4)
                    )
                }

                onFinished()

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

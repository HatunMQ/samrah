import SwiftUI

// Lets a player join a session by typing its code
struct JoinSessionView: View {
    let onJoined: () -> Void
    let onBack: () -> Void
    let onHome: () -> Void

    @State private var viewModel: JoinSessionViewModel
    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    init(network: SessionNetwork,
         onJoined: @escaping () -> Void,
         onBack: @escaping () -> Void,
         onHome: @escaping () -> Void) {
        self.onJoined = onJoined
        self.onBack = onBack
        self.onHome = onHome
        _viewModel = State(initialValue: JoinSessionViewModel(network: network))
    }
    
    var body: some View {
        PanelScreen {
            ZStack(alignment: .topLeading) {
                Image(decorative: "header_door")
                    .resizable()
                    // Stretched to match the design
                    .frame(width: 300, height: 133)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 47)
                    // Hides the empty space at the bottom of the image
                    .padding(.bottom, -18)

                // The "not found" page has its own buttons
                if viewModel.phase != .notFound {
                    BackButton(hint: "يِرَجِّعك لِصَفْحة الجَلْسات", action: onBack)
                        .disabled(viewModel.phase == .searching)
                        .padding(.horizontal, 24)
                }
            }
        } content: {
            if viewModel.phase == .notFound {
                notFoundContent
            } else {
                enterCodeContent
            }
        }
        // Keeps the layout still behind the keyboard.
        // With very large text it moves up, so the code boxes stay visible.
        .ignoresSafeArea(typeSize.isAccessibilitySize ? [] : .keyboard)
        // Tapping anywhere else closes the keyboard
        .onTapGesture { isTyping = false }
        // VoiceOver: the two-finger scrub gesture goes back too
        .accessibilityAction(.escape) {
            if viewModel.phase != .searching { onBack() }
        }
        .onChange(of: viewModel.phase) { _, newPhase in
            // Tells VoiceOver that the content changed
            if newPhase == .notFound {
                AccessibilityNotification.ScreenChanged().post()
            }
        }
    }

    private var enterCodeContent: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(spacing: 50) {
                    title("ادخل بالكود", spoken: "اُدْخُل بِالكود")

                    message("اكتب الكود اللي وصلك من صاحب الجلسة",
                            spoken: "اُكْتُب الكود اللِّي وَصَلك مِن صاحِب الجَلْسَة")

                    CodeInputView(code: $viewModel.code,
                                  length: viewModel.codeLength,
                                  isFocused: $isTyping)
                    .onChange(of: viewModel.code) {
                        viewModel.cleanCode()
                        // Closes the keyboard once the code is complete
                        if viewModel.canJoin {
                            isTyping = false
                        }
                    }
                }
                .padding(.top, 12)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(viewModel.phase == .searching ? "ندوّر الجلسة..." : "ادخل الجلسة") {
                Task {
                    if await viewModel.join() {
                        onJoined()
                    }
                }
            }
            .buttonStyle(.gold)
            .disabled(!viewModel.canJoin)
            .accessibilityLabel(viewModel.phase == .searching ? "نِدَوِّر الجَلْسَة" : "اُدْخُل الجَلْسَة")
            .accessibilityHint(viewModel.canJoin
                               ? "يِدَوِّر الجَلْسَة ويِدَخِّلك فيها"
                               : "مَقْفول، اُكْتُب الكود كامِل أوَّل")
        }
    }

    private var notFoundContent: some View {
        VStack(spacing: 12) {
            title("ما لقينا الجلسة", spoken: "ما لِقِينا الجَلْسَة")
                .padding(.top, 12)

            ScrollView {
                message("تأكّد من الكود أو اطلبه من صاحب الجلسة",
                        spoken: "تَأَكَّد مِن الكود، أو اُطْلُبه مِن صاحِب الجَلْسَة")
                    .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)

            Button("جرّب مرّة ثانية") {
                viewModel.tryAgain()
            }
            .buttonStyle(.gold)
            .accessibilityLabel("جَرِّب مَرَّة ثانية")
            .accessibilityHint("يِرَجِّعك تِكْتِب الكود مِن جِديد")

            Button("الرئيسية", action: onHome)
                .buttonStyle(.purple)
                .accessibilityLabel("الرَّئيسِيّة")
                .accessibilityHint("يِرَجِّعك لِلصَّفْحة الرَّئيسِيّة")
        }
    }

    // "spoken" has vowel marks, so VoiceOver says the words correctly
    private func title(_ text: String, spoken: String) -> some View {
        Text(text)
            .font(.samrahTitle)
            .multilineTextAlignment(.center)
            .accessibilityLabel(spoken)
            .accessibilityAddTraits(.isHeader)
            .voiceOverStartsHere()
    }

    private func message(_ text: String, spoken: String) -> some View {
        Text(text)
            .font(.samrahBody)
            .foregroundStyle(Color.samrahSecondaryText)
            .gatheredText()
            .accessibilityLabel(spoken)
    }
}

#Preview("Default") {
    JoinSessionView(network: SessionNetwork(), onJoined: { }, onBack: { }, onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    JoinSessionView(network: SessionNetwork(), onJoined: { }, onBack: { }, onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

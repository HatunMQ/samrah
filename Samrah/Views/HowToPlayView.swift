import SwiftUI

struct HowToPlayView: View {

    let onClose: () -> Void

    // MARK: - Environment

    @Environment(\.dynamicTypeSize)
    private var typeSize

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline)
    private var roleIconSize: CGFloat = 46

    // MARK: - ViewModel

    @State private var viewModel = HowToPlayViewModel()

    // MARK: - Accessibility

    @AccessibilityFocusState(for: .voiceOver)
    private var titleFocused: Bool

    // MARK: - Body

    var body: some View {

        PanelScreen {

            // MARK: - Header

            ZStack(alignment: .topLeading) {

                artwork

                BackButton(
                    hint: viewModel.currentStep.backAccessibilityHint,
                    action: viewModel.goBack
                )
                .padding(.horizontal, 24)
            }

        } content: {

            // MARK: - Main Panel

            VStack(spacing: 14) {

                if typeSize.isAccessibilitySize {

                    ScrollView {

                        VStack(spacing: 22) {

                            headerContent

                            screenContent

                            actionButtons
                        }
                    }
                    .id(viewModel.currentStep)

                } else {

                    headerContent

                    ScrollView {

                        screenContent
                            .padding(.vertical, 4)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .id(viewModel.currentStep)

                    actionButtons
                }
            }
        }

        // MARK: - VoiceOver Focus

        .task(id: viewModel.currentStep) {

            titleFocused = false

            do {

                try await Task.sleep(
                    for: .milliseconds(300)
                )

                if viewModel.audioState != .playing &&
                    viewModel.audioState != .waiting {

                    titleFocused = true
                }

            } catch {

                return
            }
        }

        // MARK: - Audio Announcements

        .onChange(of: viewModel.audioState) {
            _, newState in

            switch newState {

            case .waiting, .completed, .interrupted:

                AccessibilityNotification
                    .Announcement(viewModel.audioStatusText)
                    .post()

            case .idle, .playing, .unavailable:

                break
            }
        }

        // MARK: - Accessibility Escape

        .accessibilityAction(.escape) {

            viewModel.goBack()
        }

        // MARK: - Dismiss

        .onChange(of: viewModel.shouldDismiss) {
            _, shouldDismiss in

            if shouldDismiss {

                onClose()
            }
        }

        // MARK: - Stop Audio

        .onDisappear {

            viewModel.stopAudio()
        }

        // MARK: - Audio Alert

        .alert(
            "تعذّر تشغيل الصوت الخاص",
            isPresented: $viewModel.showAudioAlert
        ) {

            Button("حسنًا", role: .cancel) {}

        } message: {

            Text(
                "تأكد من توصيل سماعاتك أو جرّب رفع الجوال لأذنك، ثم أعد الاختبار."
            )
        }
    }

    // MARK: - Artwork

    @ViewBuilder
    private var artwork: some View {

        if viewModel.currentStep == .roles {

            Image(decorative: viewModel.currentStep.imageName)
                .resizable()
                .scaledToFit()
                // Tucks the bottom of the wall behind the panel
                .padding(.bottom, -21)

        } else {

            Image(decorative: viewModel.currentStep.imageName)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(maxHeight: 120)
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                .padding(.bottom, viewModel.currentStep == .introduction ? 0 : 16)
        }
    }

    // MARK: - Header Content

    private var headerContent: some View {

        VStack(spacing: 13) {

            if viewModel.currentStep.pageNumber != nil {

                progressIndicator
            }

            Text(viewModel.currentStep.title)
                .font(.samrahTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityLabel(screenAccessibilityTitle)
        }
    }

    // MARK: - Accessible Title

    private var screenAccessibilityTitle: String {

        let title = viewModel.currentStep.title

        guard let page = viewModel.currentStep.pageNumber else {
            return title
        }

        return "\(title)، الصفحة \(page.arabicDigits) من \(HowToPlayStep.pageCount.arabicDigits)"
    }

    // MARK: - Progress Indicator

    private var progressIndicator: some View {

        HStack(spacing: 7) {

            ForEach(1...HowToPlayStep.pageCount, id: \.self) { page in

                let isCurrent = viewModel.currentStep.pageNumber == page

                Capsule()
                    .fill(
                        isCurrent
                        ? Color.samrahGoldButton
                        : Color.samrahSecondaryText.opacity(0.3)
                    )
                    .frame(
                        width: isCurrent ? 22 : 7,
                        height: 7
                    )
            }
        }
        .animation(
            reduceMotion
            ? nil
            : .easeInOut(duration: 0.25),
            value: viewModel.currentStep
        )
        .accessibilityHidden(true)
    }

    // MARK: - Screen Content

    @ViewBuilder
    private var screenContent: some View {

        switch viewModel.currentStep {

        case .introduction:

            introductionContent

        case .roles:

            rolesContent

        case .round:

            roundContent

        case .phone:

            phoneContent

        case .winning:

            winningContent

        case .privacy:

            privacyContent

        case .privacyTest:

            privacyTestContent
        }
    }

    // MARK: - Introduction

    private var introductionContent: some View {

        VStack(spacing: 24) {

            Text("هدف أهل الحارة كشف العصابة")
                .font(.samrahPlayerName)

            Text(
                "فهد يعلّمكم أدواركم ويعلن عن النتائج. خلّ جوالك قريب منك واكتم عن دورك."
            )
            .font(.samrahBody)
            .lineSpacing(8)
            .gatheredText()
            // Vowel marks and short sentences, so VoiceOver doesn't run the words together
            .accessibilityLabel("فَهْد يِعَلِّمكم أَدْوارَكم، ويِعْلِن عَن النَّتائِج. خَلّ جَوّالَك قَرِيب مِنَّك. واكْتِم عَن دَوْرَك.")
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 10)
        .padding(.top, 36)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Roles

    private var rolesContent: some View {

        VStack(spacing: 10) {

            roleCard(
                icon: "role_gang_mask",
                title: "العصابة",
                description: "يتفقون كل ليلة على لاعب يطلّعونه من اللعبة."
            )

            roleCard(
                icon: "role_guard_shield",
                title: "حارس الحارة",
                description: "يحمي لاعب أو يحمي نفسه، وما يقدر يحمي نفس الشخص ليلتين ورا بعض."
            )

            roleCard(
                icon: "role_tracker_lens",
                title: "قصّاص الأثر",
                description: "يفحص لاعب ويعرف إذا كان من العصابة أو من أهل الحارة."
            )

            roleCard(
                icon: "role_house",
                title: "أهل الحارة",
                description: "يتناقشون ويصوّتون لكشف أفراد العصابة."
            )
        }
    }

    // MARK: - Role Card

    private func roleCard(
        icon: String? = nil,
        title: String,
        description: String
    ) -> some View {

        // The icon sits beside the text, or above it when the text is very large
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))

        return layout {

            if let icon {

                // Every icon gets the same space, so all texts start on one line
                Image(decorative: icon)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(width: roleIconSize, height: roleIconSize)
            }

            VStack(alignment: .leading, spacing: 6) {

                Text(title)
                    .font(.samrahPlayerName)
                    .foregroundStyle(Color.samrahGoldButton)

                Text(description)
                    .font(.samrahBody)
                    .lineSpacing(4)
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 14)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Round Content

    private var roundContent: some View {

        VStack(spacing: 0) {

            roundStep(
                number: "١",
                title: "بداية الليل",
                description: "اسمع نداء فهد وانتظر إشارتك."
            )

            informationDivider

            roundStep(
                number: "٢",
                title: "العصابة",
                description: "تتفق العصابة على لاعب خلال ٤٥ ثانية."
            )

            informationDivider

            roundStep(
                number: "٣",
                title: "الحارس وقصّاص الأثر",
                description: "الحارس يحمي والقصّاص يفحص."
            )

            informationDivider

            roundStep(
                number: "٤",
                title: "الصباح والنقاش",
                description: "نسمع النتيجة ونتناقش لمدة دقيقتين."
            )

            informationDivider

            roundStep(
                number: "٥",
                title: "التصويت",
                description: "نصوّت خلال ٢٠ ثانية، وإذا تعادلوا نعيد التصويت مرة وحدة."
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
    }

    // MARK: - Round Step

    private func roundStep(
        number: String,
        title: String,
        description: String
    ) -> some View {

        HStack(alignment: .top, spacing: 14) {

            Text(number)
                .font(.samrahPlayerName)
                .foregroundStyle(Color.samrahGoldButton)
                .frame(minWidth: 34, minHeight: 34)
                .background {

                    Circle()
                        .fill(Color.samrahGoldButton.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 5) {

                Text(title)
                    .font(.samrahPlayerName)

                Text(description)
                    .font(.samrahBody)
                    .foregroundStyle(Color.samrahSecondaryText)
                    .lineSpacing(4)
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "الخطوة \(number) من ٥، \(title)، \(description)"
        )
    }

    // MARK: - Divider

    private var informationDivider: some View {

        Divider()
            .overlay(
                Color.samrahSecondaryText.opacity(0.2)
            )
            .padding(.leading, 48)
            .accessibilityHidden(true)
    }

    // MARK: - Winning Content

    private var winningContent: some View {

        VStack(spacing: 18) {

            roleCard(
                title: "فوز أهل الحارة",
                description: "يفوز أهل الحارة إذا طلّعوا كل أفراد العصابة."
            )

            roleCard(
                title: "فوز العصابة",
                description: "تفوز العصابة إذا صار عددهم يساوي عدد أهل الحارة أو أكثر."
            )
        }
        .padding(.top, 30)
    }

    // MARK: - Phone Content

    // How to play with VoiceOver: vibration, Fahd's voice, choosing and the timer
    private var phoneContent: some View {

        VStack(spacing: 10) {

            roleCard(
                title: "الاهتزاز",
                description: "جوالات الكل تهتز مع بعض لما توصلكم أدواركم، ولما يبدأ الليل، ولما يطلع الصباح. ودورك بالليل تعرفه من صوت فهد ومن جوالك."
            )

            roleCard(
                title: "صوت فهد",
                description: "فهد يعلن كل شي بصوت عالي. تقدر توقفه أو تعيده إذا ضغطت مرتين بإصبعين."
            )

            roleCard(
                title: "الاختيار والتصويت",
                description: "اسحب يمين ويسار بين أسماء اللاعبين، واضغط مرتين على الاسم، وبعدها اضغط زر التأكيد."
            )

            roleCard(
                title: "الوقت",
                description: "العداد فوق الشاشة، وجوالك ينبهك لما يبقى عشر ثواني."
            )

            roleCard(
                title: "النتائج",
                description: "النتيجة تنقرأ لك وتختفي لحالها، ما تحتاج تضغط شي."
            )
        }
    }

    // MARK: - Privacy Content

    private var privacyContent: some View {

        VStack(spacing: 24) {

            Text("إذا اهتز جوالك")
                .font(.samrahPlayerName)
                .foregroundStyle(Color.samrahGoldButton)

            Text(
                "ارفع جوالك لأذنك أو استخدم سماعاتك عشان تسمع رسالتك لحالك."
            )
            .gatheredText()

            Text(
                "وانتبه لا تقول دورك ولا تعلّق على اختيارات الليل."
            )
            .gatheredText()
        }
        .font(.samrahBody)
        .multilineTextAlignment(.center)
        .lineSpacing(8)
        .padding(.horizontal, 10)
        .padding(.top, 32)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Privacy Test Content

    private var privacyTestContent: some View {

        VStack(spacing: 24) {

            Text("بتسمع عبارة «حيّاك في سمرة»")
                .font(.samrahPlayerName)

            Text(
                "إذا أحد غيرك سمعها، اشبك سماعاتك وجرّب مرة ثانية."
            )
            .font(.samrahBody)
            .lineSpacing(8)
            .gatheredText()

            audioStatusCard
        }
        .multilineTextAlignment(.center)
        .padding(.top, 24)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Audio Status Card

    private var audioStatusCard: some View {

        VStack(spacing: 14) {

            Image(systemName: audioStatusIcon)
                .font(.samrahCodeDigit)

            Text(viewModel.audioStatusText)
                .font(.samrahPlayerName)
        }
        .foregroundStyle(Color.samrahGoldButton)
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.audioStatusText)
    }

    // MARK: - Audio Icon

    private var audioStatusIcon: String {

        switch viewModel.audioState {

        case .idle:
            return "headphones"

        case .waiting:
            return "iphone.radiowaves.left.and.right"

        case .playing:
            return "waveform"

        case .completed:
            return "checkmark.circle.fill"

        case .interrupted:
            return "pause.circle.fill"

        case .unavailable:
            return "exclamationmark.triangle.fill"
        }
    }

    // The privacy test's button opens only after the test sound played
    private var isPrimaryLocked: Bool {
        viewModel.currentStep == .privacyTest && !viewModel.canConfirmAudio
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {

        VStack(spacing: 12) {

            Button(viewModel.currentStep.primaryButtonTitle) {

                viewModel.primaryAction()
            }
            .buttonStyle(.gold)
            .disabled(isPrimaryLocked)
            .accessibilityHint(
                isPrimaryLocked
                ? "مقفل لين تسمع صوت التجربة. ارفع جوالك لأذنك أو البس سماعتك، أو اضغط أعد الاختبار"
                : viewModel.currentStep.primaryAccessibilityHint
            )

            if let title = viewModel.currentStep.secondaryButtonTitle {

                Button(title) {

                    viewModel.secondaryAction()
                }
                .buttonStyle(.purple)
                .accessibilityHint(viewModel.currentStep.secondaryAccessibilityHint)
            }
        }
    }
}

// MARK: - Preview

#Preview("Default") {

    HowToPlayView(onClose: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {

    HowToPlayView(onClose: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

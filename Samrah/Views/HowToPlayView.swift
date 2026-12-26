import SwiftUI
import UIKit

struct HowToPlayView: View {

    // MARK: - Environment

    @Environment(\.dismiss)
    private var dismiss

    @Environment(\.dynamicTypeSize)
    private var typeSize

    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    // MARK: - ViewModel

    @StateObject private var viewModel: HowToPlayViewModel

    // MARK: - Accessibility

    @AccessibilityFocusState(for: .voiceOver)
    private var titleFocused: Bool

    // MARK: - Initialization

    init(
        initialStep: HowToPlayStep = .introduction
    ) {
        _viewModel = StateObject(
            wrappedValue: HowToPlayViewModel(
                initialStep: initialStep
            )
        )
    }

    // MARK: - Artwork Height

    private var artworkRatio: CGFloat {

        if typeSize.isAccessibilitySize {
            return 0.12
        }

        switch viewModel.currentStep {

        case .roles:
            return 0.15

        case .round:
            return 0.16

        case .introduction:
            return 0.23

        case .winning:
            return 0.23

        case .privacy, .privacyTest:
            return 0.22
        }
    }

    // MARK: - Body

    var body: some View {

        ZStack {

            Color.night
                .ignoresSafeArea()

            GeometryReader { geometry in

                let artworkHeight = max(
                    90,
                    geometry.size.height * artworkRatio
                )

                let overlap: CGFloat =
                    viewModel.currentStep == .roles ? 24 : 0

                VStack(spacing: -overlap) {

                    // MARK: - Header

                    ZStack(alignment: .topTrailing) {

                        if viewModel.currentStep == .roles {

                            GuideSkyline()
                                .accessibilityHidden(true)

                        } else {

                            HowToPlayArtwork(
                                step: viewModel.currentStep
                            )
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity,
                                alignment: .bottom
                            )
                            .accessibilityHidden(true)
                        }

                        backButton
                            .padding(.horizontal, 24)
                            .padding(.top, 8)
                    }
                    .frame(height: artworkHeight + overlap)

                    // MARK: - Main Panel

                    VStack(spacing: 14) {

                        if typeSize.isAccessibilitySize {

                            ScrollView {

                                VStack(spacing: 22) {

                                    headerContent

                                    screenContent

                                    actionButtons
                                }
                                .padding(.vertical, 6)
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
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 18)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )
                    .background {

                        UnevenRoundedRectangle(
                            topLeadingRadius: 34,
                            topTrailingRadius: 34
                        )
                        .fill(Color.panel)
                        .ignoresSafeArea(edges: .bottom)
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .environment(
            \.locale,
            Locale(identifier: "ar_SA")
        )
        .preferredColorScheme(.dark)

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

            guard UIAccessibility.isVoiceOverRunning else {
                return
            }

            switch newState {

            case .waiting, .completed, .interrupted:

                UIAccessibility.post(
                    notification: .announcement,
                    argument: viewModel.audioStatusText
                )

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
                dismiss()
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

    // MARK: - Back Button

    private var backButton: some View {

        Button {

            viewModel.goBack()

        } label: {

            Image(systemName: "chevron.left")
                .environment(
                    \.layoutDirection,
                    .leftToRight
                )
                .font(
                    .system(
                        size: 19,
                        weight: .semibold
                    )
                )
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .contentShape(Circle())
                .background {

                    backButtonBackground
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("رجوع")
        .accessibilityHint(backAccessibilityHint)
    }

    // MARK: - Back Button Background

    @ViewBuilder
    private var backButtonBackground: some View {

        if reduceTransparency {

            Circle()
                .fill(Color.tile)

        } else {

            #if compiler(>=6.2)

            if #available(iOS 26.0, *) {

                Circle()
                    .fill(.clear)
                    .glassEffect(
                        .regular.interactive(),
                        in: Circle()
                    )

            } else {

                fallbackBackButton
            }

            #else

            fallbackBackButton

            #endif
        }
    }

    private var fallbackBackButton: some View {

        Circle()
            .fill(.ultraThinMaterial)
            .overlay {

                Circle()
                    .fill(Color.white.opacity(0.08))
            }
            .overlay {

                Circle()
                    .strokeBorder(
                        Color.white.opacity(0.25),
                        lineWidth: 1
                    )
            }
    }

    // MARK: - Back Accessibility

    private var backAccessibilityHint: String {

        switch viewModel.currentStep {

        case .introduction:
            return "العودة إلى الصفحة الرئيسية"

        case .roles:
            return "العودة إلى مقدمة اللعبة"

        case .round:
            return "العودة إلى الأدوار"

        case .winning:
            return "العودة إلى ترتيب الجولة"

        case .privacy:
            return "العودة إلى تعليمات اللعبة"

        case .privacyTest:
            return "العودة إلى رسالة فهد"
        }
    }

    // MARK: - Header Content

    private var headerContent: some View {

        VStack(spacing: 13) {

            if currentStepNumber != nil {

                progressIndicator
            }

            Text(viewModel.currentStep.title)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityLabel(screenAccessibilityTitle)
        }
    }

    // MARK: - Current Step

    private var currentStepNumber: Int? {

        switch viewModel.currentStep {

        case .introduction:
            return 0

        case .roles:
            return 1

        case .round:
            return 2

        case .winning:
            return 3

        case .privacy, .privacyTest:
            return nil
        }
    }

    // MARK: - Accessible Title

    private var screenAccessibilityTitle: String {

        if let step = currentStepNumber {

            return "\(viewModel.currentStep.title)، الصفحة \(step + 1) من ٤"
        }

        return viewModel.currentStep.title
    }

    // MARK: - Progress Indicator

    private var progressIndicator: some View {

        HStack(spacing: 7) {

            ForEach(0..<4, id: \.self) { index in

                Capsule()
                    .fill(
                        currentStepNumber == index
                        ? Color.gold
                        : Color.white.opacity(0.2)
                    )
                    .frame(
                        width: currentStepNumber == index
                        ? 22 : 7,
                        height: 7
                    )
            }
        }
        .animation(
            reduceMotion
            ? nil
            : .easeInOut(duration: 0.25),
            value: currentStepNumber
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
                .font(.title3.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text(
                "فهد يعلّمكم أدواركم ويعلن عن النتائج. خلّ جوالك قريب منك واكتم عن دورك."
            )
            .font(.body)
            .foregroundStyle(.white.opacity(0.9))
            .multilineTextAlignment(.center)
            .lineSpacing(8)
        }
        .padding(.horizontal, 10)
        .padding(.top, 36)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Roles

    private var rolesContent: some View {

        VStack(spacing: 10) {

            roleCard(
                title: "العصابة",
                description: "يتفقون كل ليلة على لاعب يطلّعونه من اللعبة."
            )

            roleCard(
                title: "حارس الحارة",
                description: "يحمي لاعب أو يحمي نفسه، وما يقدر يحمي نفس الشخص ليلتين ورا بعض."
            )

            roleCard(
                title: "قصّاص الأثر",
                description: "يفحص لاعب ويعرف إذا كان من العصابة أو من أهل الحارة."
            )

            roleCard(
                title: "أهل الحارة",
                description: "يتناقشون ويصوّتون لكشف أفراد العصابة."
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Role Card

    private func roleCard(
        title: String,
        description: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 6) {

            Text(title)
                .font(.headline)
                .foregroundStyle(Color.gold)

            Text(description)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
                .lineSpacing(4)
                .multilineTextAlignment(.leading)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 14)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background {

            informationBackground
        }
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
                description: "تتفق العصابة على لاعب خلال ٣٠ ثانية."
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
        .background {

            informationBackground
        }
    }

    // MARK: - Round Step

    private func roundStep(
        number: String,
        title: String,
        description: String
    ) -> some View {

        HStack(alignment: .top, spacing: 14) {

            Text(number)
                .font(.headline.bold())
                .foregroundStyle(Color.gold)
                .frame(minWidth: 34, minHeight: 34)
                .background {

                    Circle()
                        .fill(Color.gold.opacity(0.12))
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {

                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineSpacing(4)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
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

        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 48)
            .accessibilityHidden(true)
    }

    // MARK: - Glass Card Background

    @ViewBuilder
    private var informationBackground: some View {

        let shape = RoundedRectangle(
            cornerRadius: 20,
            style: .continuous
        )

        if reduceTransparency {

            shape.fill(Color.tile)

        } else {

            shape
                .fill(.ultraThinMaterial)
                .overlay {

                    shape.fill(
                        Color.tile.opacity(0.38)
                    )
                }
                .overlay {

                    shape.strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.22),
                                .white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                }
        }
    }

    // MARK: - Winning Content

    private var winningContent: some View {

        VStack(spacing: 18) {

            roleCard(
                title: "فوز أهل الحارة",
                description: "يفوز أهل الحارة إذا كشفوا جميع أفراد العصابة."
            )

            roleCard(
                title: "فوز العصابة",
                description: "تفوز العصابة إذا قدرت تسيطر على الحارة."
            )
        }
        .padding(.top, 30)
    }

    // MARK: - Privacy Content

    private var privacyContent: some View {

        VStack(spacing: 24) {

            Text("إذا اهتز جوالك")
                .font(.title3.bold())
                .foregroundStyle(Color.gold)

            Text(
                "ارفع جوالك لأذنك أو استخدم سماعاتك عشان تسمع رسالتك لحالك."
            )

            Text(
                "وانتبه لا تقول دورك ولا تعلّق على اختيارات الليل."
            )
        }
        .font(.body)
        .foregroundStyle(.white)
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
                .font(.headline)
                .foregroundStyle(.white)

            Text(
                "إذا أحد غيرك سمعها، اشبك سماعاتك وجرّب مرة ثانية."
            )
            .font(.body)
            .foregroundStyle(.white.opacity(0.85))
            .lineSpacing(8)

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
                .font(.system(size: 32))
                .foregroundStyle(audioStatusColor)
                .accessibilityHidden(true)

            Text(viewModel.audioStatusText)
                .font(.headline)
                .foregroundStyle(audioStatusColor)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background {

            informationBackground
        }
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

    // MARK: - Audio Color

    private var audioStatusColor: Color {

        switch viewModel.audioState {

        case .completed:
            return Color(rgb: 0x83DFB5)

        case .interrupted, .unavailable:
            return Color(rgb: 0xFFB6A8)

        default:
            return Color.gold
        }
    }

    // MARK: - Primary Button Title

    private var primaryButtonTitle: String {

        switch viewModel.currentStep {

        case .winning:
            return "فهمت، يلا نلعب!"

        default:
            return viewModel.currentStep.primaryButtonTitle
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {

        VStack(spacing: 12) {

            Button {

                viewModel.primaryAction()

            } label: {

                Text(primaryButtonTitle)
            }
            .buttonStyle(
                SamrahActionStyle(primary: true)
            )
            .disabled(
                viewModel.currentStep == .privacyTest &&
                !viewModel.canConfirmAudio
            )

            if viewModel.currentStep == .introduction {

                Button {

                    viewModel.secondaryAction()

                } label: {

                    Text("خصوصية الصوت")
                }
                .buttonStyle(SamrahActionStyle())
            }

            if viewModel.currentStep == .privacyTest {

                Button {

                    viewModel.secondaryAction()

                } label: {

                    HStack(spacing: 8) {

                        Image(systemName: "arrow.clockwise")
                            .accessibilityHidden(true)

                        Text("أعد الاختبار")
                    }
                }
                .buttonStyle(SamrahActionStyle())
            }
        }
    }
}

// MARK: - Pixel Art Skyline

private struct GuideSkyline: View {

    var body: some View {

        Canvas { context, size in

            let unit = size.width / 100

            // MARK: - Pixel Drawing

            func pixel(
                _ x: CGFloat,
                _ y: CGFloat,
                _ width: CGFloat,
                _ height: CGFloat,
                _ color: Color
            ) {

                let rectangle = CGRect(
                    x: x * unit,
                    y: y,
                    width: width * unit,
                    height: height * unit
                )

                context.fill(
                    Path(rectangle),
                    with: .color(color)
                )
            }

            // MARK: - Stars

            let stars: [(CGFloat, CGFloat)] = [
                (22, 0.18),
                (39, 0.33),
                (55, 0.12),
                (72, 0.25),
                (89, 0.15),
                (47, 0.55)
            ]

            for (x, y) in stars {

                pixel(
                    x,
                    size.height * y,
                    0.7,
                    0.7,
                    .white
                )
            }

            // MARK: - Pixel Moon

            let moonX: CGFloat = 63

            let moonY = size.height * 0.23

            let moonPattern = [

                "...GGG...",
                "..GG.....",
                ".GG......",
                ".GG......",
                ".GG......",
                "..GG...G.",
                "...GGGG.."
            ]

            let moonUnit: CGFloat = 3

            for (row, line) in moonPattern.enumerated() {

                for (column, character) in line.enumerated() {

                    if character == "G" {

                        let rect = CGRect(
                            x: moonX * unit +
                            CGFloat(column) * moonUnit,

                            y: moonY +
                            CGFloat(row) * moonUnit,

                            width: moonUnit,

                            height: moonUnit
                        )

                        context.fill(
                            Path(rect),
                            with: .color(Color.gold)
                        )
                    }
                }
            }

            // MARK: - Buildings

            let buildings: [
                (CGFloat, CGFloat, CGFloat)
            ] = [

                (0, 12, 0.38),
                (8, 11, 0.48),
                (19, 10, 0.33),
                (29, 9, 0.41),
                (38, 12, 0.26),
                (50, 11, 0.30),
                (61, 10, 0.25),
                (71, 9, 0.40),
                (80, 12, 0.49),
                (92, 10, 0.35)
            ]

            for (x, width, ratio) in buildings {

                let buildingHeight = size.height * ratio

                let y = size.height - buildingHeight

                let building = CGRect(
                    x: x * unit,
                    y: y,
                    width: width * unit,
                    height: buildingHeight
                )

                context.fill(
                    Path(building),
                    with: .color(
                        Color(rgb: 0x34335D)
                    )
                )

                // Roof

                pixel(
                    x + 1,
                    y - 5,
                    2,
                    1.3,
                    Color(rgb: 0x34335D)
                )

                pixel(
                    x + width - 3,
                    y - 5,
                    2,
                    1.3,
                    Color(rgb: 0x34335D)
                )

                // Windows

                pixel(
                    x + 2,
                    y + 9,
                    1.4,
                    2.4,
                    Color.night
                )

                pixel(
                    x + width - 3.4,
                    y + 9,
                    1.4,
                    2.4,
                    Color.night
                )
            }
        }
    }
}

// MARK: - Previews

#Preview("مين في الحارة؟") {

    HowToPlayView(
        initialStep: .roles
    )
}

#Preview("من الليل للصباح") {

    HowToPlayView(
        initialStep: .round
    )
}

#Preview("كيف نلعب؟") {

    HowToPlayView(
        initialStep: .introduction
    )
}

#Preview("متى نفوز؟") {

    HowToPlayView(
        initialStep: .winning
    )
}

#Preview("رسالة من فهد") {

    HowToPlayView(
        initialStep: .privacy
    )
}

#Preview("اختبار الخصوصية") {

    HowToPlayView(
        initialStep: .privacyTest
    )
}

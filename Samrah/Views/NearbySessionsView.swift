import SwiftUI

// Shows the sessions around this phone. Pressing one joins it without a code.
struct NearbySessionsView: View {
    let onJoined: () -> Void
    let onBack: () -> Void
    let onHome: () -> Void

    @State private var viewModel: NearbySessionsViewModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase

    init(network: SessionNetwork,
         onJoined: @escaping () -> Void,
         onBack: @escaping () -> Void,
         onHome: @escaping () -> Void) {
        self.onJoined = onJoined
        self.onBack = onBack
        self.onHome = onHome
        _viewModel = State(initialValue: NearbySessionsViewModel(network: network))
    }

    var body: some View {
        PanelScreen {
            header
        } content: {
            if viewModel.phase == .failed {
                failedContent
            } else if viewModel.sessions.isEmpty {
                lookingContent
            } else {
                sessionsContent
            }
        }
        // VoiceOver: the two-finger scrub gesture goes back too
        .accessibilityAction(.escape) {
            if viewModel.phase != .joining { onBack() }
        }
        // Looks as long as the page is open. Starts again when the player comes back,
        // for example after allowing the local network. Stops before connecting to a session,
        // so the search doesn't disturb the connection.
        .task(id: scenePhase == .active && viewModel.phase == .looking) {
            if scenePhase == .active && viewModel.phase == .looking {
                await viewModel.findSessions()
            }
        }
        .onChange(of: viewModel.sessions) { oldSessions, newSessions in
            // VoiceOver announces each new session
            for session in newSessions where !oldSessions.contains(where: { $0.id == session.id }) {
                announce("لِقِينا جَلْسَة \(session.hostName)")
            }
        }
        .onChange(of: viewModel.phase) { _, newPhase in
            switch newPhase {
            case .joining:
                announce("لَحْظة، نِدَخِّلك الجَلْسَة")
            case .failed:
                // Tells VoiceOver that the content changed
                AccessibilityNotification.ScreenChanged().post()
            case .looking:
                break
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        ZStack(alignment: .topLeading) {
            // Hidden with very large text to leave room for the sessions
            if !typeSize.isAccessibilitySize {
                Image(decorative: "header_people")
                    .resizable()
                    .scaledToFit()
                    // The image has empty space around the artwork
                    .frame(height: 133)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 26)
            }

            // The "failed" page has its own buttons
            if viewModel.phase != .failed {
                BackButton(hint: "يِرَجِّعك لِصَفْحة الجَلْسات", action: onBack)
                    .disabled(viewModel.phase == .joining)
                    .padding(.horizontal, 24)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Looking

    private var lookingContent: some View {
        VStack(spacing: 12) {
            pageTitle
                .padding(.top, 12)

            ScrollView {
                VStack(spacing: 20) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(Color.samrahGoldButton)
                        .accessibilityHidden(true)

                    message("ندوّر الجلسات اللي حولك. خلّ الواي فاي شغّال وخلّكم قريبين من بعض",
                            spoken: "نِدَوِّر الجَلْسات اللِّي حَوْلَك. خَلّ الواي فاي شَغّال، وخَلّكم قَرِيبين مِن بَعَض")
                }
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    // MARK: - Sessions

    private var sessionsContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                pageTitle

                message("اضغط على جلسة ربعك عشان تدخل",
                        spoken: "اِضْغَط على جَلْسَة رَبْعَك عَشان تِدْخِل")

                VStack(spacing: 10) {
                    ForEach(viewModel.sessions) { session in
                        sessionButton(session)
                    }
                }
                .padding(.top, 8)
            }
            .padding(.top, 12)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func sessionButton(_ session: NearbySession) -> some View {
        let isJoining = viewModel.phase == .joining && viewModel.chosenSession == session

        return Button {
            Task {
                if await viewModel.join(session) {
                    onJoined()
                }
            }
        } label: {
            PlayerCard(name: "جلسة \(session.hostName)",
                       avatar: session.hostAvatar,
                       subtitle: isJoining ? "ندخّلك الجلسة..." : nil)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.phase == .joining)
        .accessibilityLabel("جَلْسَة \(session.hostName)")
        .accessibilityHint("يِدَخِّلك الجَلْسَة بِدون كود")
    }

    // MARK: - Failed

    private var failedContent: some View {
        VStack(spacing: 12) {
            title("ما قدرنا ندخّلك", spoken: "ما قِدَرْنا نِدَخِّلك")
                .padding(.top, 12)

            ScrollView {
                message("يمكن الجلسة بدأت أو تقفّلت",
                        spoken: "يِمْكِن الجَلْسَة بَدَأَت أو تْقَفَّلَت")
                    .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)

            Button("جرّب مرّة ثانية") {
                viewModel.tryAgain()
            }
            .buttonStyle(.gold)
            .accessibilityLabel("جَرِّب مَرَّة ثانية")
            .accessibilityHint("يِرَجِّعك لِلجَلْسات القَرِيبة")

            Button("الرئيسية", action: onHome)
                .buttonStyle(.purple)
                .accessibilityLabel("الرَّئيسِيّة")
                .accessibilityHint("يِرَجِّعك لِلصَّفْحة الرَّئيسِيّة")
        }
    }

    // MARK: - Text

    private var pageTitle: some View {
        title("جلسات قريبة منك", spoken: "جَلْسات قَرِيبة مِنَّك")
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

    private func announce(_ text: String) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}

#Preview("Default") {
    NearbySessionsView(network: SessionNetwork(), onJoined: { }, onBack: { }, onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    NearbySessionsView(network: SessionNetwork(), onJoined: { }, onBack: { }, onHome: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

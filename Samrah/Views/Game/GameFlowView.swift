//
//  GameFlowView.swift
//  Samrah
//
//  يعرض الشاشة المناسبة حسب مرحلة اللعبة.
//

import SwiftUI
import UIKit

struct GameFlowView: View {
    @State private var store: GameStore
    @State private var dialog: Dialog?

    private enum Dialog: Identifiable, Equatable {
        case confirmLeave
        case playerLeft(name: String)

        var id: String {
            switch self {
            case .confirmLeave:         return "confirmLeave"
            case .playerLeft(let name): return name
            }
        }
    }

    /// بعد تأكيد المغادرة (يربطها الفريق بشاشة "طلعت من الجلسة")
    private let onLeaveConfirmed: () -> Void
    /// Leaves the session and goes to the home screen
    private let onHome: () -> Void

    /// تنفتح بعد "ابدأ اللعبة" في "اكتملت اللمّة"، مع جلسة الشبكة الحقيقية:
    ///   GameFlowView(session: networkSession, onLeaveConfirmed: {...}, onHome: {...})
    init(session: GameSessionService,
         onLeaveConfirmed: @escaping () -> Void = {},
         onHome: @escaping () -> Void = {}) {
        _store = State(initialValue: GameStore(session: session))
        self.onLeaveConfirmed = onLeaveConfirmed
        self.onHome = onHome
    }

    var body: some View {
        Group {
            switch store.phase {
            case .storyIntro:
                StoryIntroView(onLeave: leave)
            case .rolePrivateMessage:
                PrivateMessageView(lines: PrivateMessageView.roleLines,
                                   onReady: { store.listenToRole() },
                                   onLeave: leave)
            case .roleReveal:
                RoleRevealView(onLeave: leave)
            case .roleWaiting:
                RoleWaitingView(onLeave: leave)
            case .nightStart:
                NightStartView(onLeave: leave)
            case .gangWake:
                RoleCallView(roleName: "العصابة", onLeave: leave)
            case .gangChoose:
                GangChooseView(onLeave: leave)
            case .gangWaiting:
                GangWaitingView(onLeave: leave)
            case .gangAgreed:
                GangAgreedView(onLeave: leave)
            case .gangTimeUp:
                GangTimeUpView(onLeave: leave)
            case .guardianWake:
                RoleCallView(roleName: "حارِس الحارة", onLeave: leave)
            case .guardianChoose:
                GuardianChooseView(onLeave: leave)
            case .guardianDone:
                GuardianDoneView(onLeave: leave)
            case .trackerWake:
                RoleCallView(roleName: "قصّاص الأثر", onLeave: leave)
            case .trackerChoose:
                TrackerChooseView(onLeave: leave)
            case .trackerResult:
                TrackerResultView(onLeave: leave)
            case .asleep:
                AsleepView(onLeave: leave)
            case .sunrise:
                SunriseView(onLeave: leave)
            case .nightResult:
                NightResultView(onLeave: leave)
            case .discussion:
                DiscussionView(onLeave: leave)
            case .voteChoose:
                VoteView(onLeave: leave)
            case .voteDone:
                VoteDoneView(onLeave: leave)
            case .voteTimeUp:
                VoteDoneView(timedOut: true, onLeave: leave)
            case .voteResult:
                VoteResultView(onLeave: leave)
            case .gameOver:
                GameOverView(onHome: {
                    NarratorPlayer.shared.stop()
                    onHome()
                })
            }
        }
        // Stop or repeat Fahd's voice on this phone
        .safeAreaInset(edge: .bottom) {
            if store.canControlNarrator {
                GameButton(title: store.isNarratorPlaying ? "إيقاف صوت فهد" : "إعادة صوت فهد",
                           style: .secondary,
                           action: toggleNarrator)
                    .padding(.horizontal, 26)
                    .padding(.bottom, 8)
            }
        }
        // VoiceOver: a double tap with two fingers does the same
        .accessibilityAction(.magicTap, toggleNarrator)
        .environment(store)
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.easeInOut(duration: 0.25), value: store.phase)
        .onAppear { store.start() }
        // Leaving the game, or losing the session, ends the night sound
        .onDisappear { NarratorPlayer.shared.stopNightSound() }
        .onChange(of: store.phase) { _, _ in
            // While Fahd speaks on this phone, VoiceOver waits, then reads the title
            guard !store.isNarratorPlaying else { return }
            // VoiceOver يبدأ يقرأ الشاشة الجديدة من أولها
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
        .onChange(of: store.allPlayers) { oldPlayers, newPlayers in
            showDeparture(from: oldPlayers, to: newPlayers)
        }
        .fullScreenCover(item: $dialog) { dialog in
            switch dialog {
            case .confirmLeave:
                LeaveSessionDialog(isHost: store.session.isHost,
                                   playersCount: store.allPlayers.count,
                                   onStay: { self.dialog = nil },
                                   onLeave: confirmLeave)
            case .playerLeft(let name):
                SamrahDialog(title: "\(name) غادر الجلسة",
                             message: "بنكمل باللاعبين الموجودين. دوره ما ينكشف لين النهاية.") {
                    GameButton(title: "كمّل") {
                        self.dialog = nil
                    }
                    GameButton(title: "غادر الجلسة", style: .secondary, action: leave)
                }
            }
        }
    }

    // MARK: - صوت فهد

    private func toggleNarrator() {
        if store.isNarratorPlaying {
            store.stopNarration()
        } else if store.canControlNarrator {
            store.replayNarration()
        }
    }

    // MARK: - المغادرة

    private func leave() { dialog = .confirmLeave }

    private func confirmLeave() {
        dialog = nil
        NarratorPlayer.shared.stop()
        onLeaveConfirmed()
    }

    // Tells everyone when a player leaves. Not needed once the game is over.
    private func showDeparture(from oldPlayers: [Player], to newPlayers: [Player]) {
        guard store.phase != .gameOver, dialog == nil, !newPlayers.isEmpty,
              let player = oldPlayers.first(where: { !newPlayers.contains($0) }) else { return }
        dialog = .playerLeft(name: player.name)
    }
}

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
    @State private var showLeaveAlert = false

    /// بعد تأكيد المغادرة (يربطها الفريق بشاشة "طلعت من الجلسة")
    private let onLeaveConfirmed: () -> Void

    /// تنفتح بعد "ابدأ اللعبة" في "اكتملت اللمّة"، مع جلسة الشبكة الحقيقية:
    ///   GameFlowView(session: networkSession, onGangTurnFinished: {...}, onLeaveConfirmed: {...})
    init(session: GameSessionService,
         onLeaveConfirmed: @escaping () -> Void = {}) {
        _store = State(initialValue: GameStore(session: session))
        self.onLeaveConfirmed = onLeaveConfirmed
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
            case .gangPrivateMessage:
                PrivateMessageView(lines: PrivateMessageView.gangLines,
                                   onReady: { store.listenToGangMessage() },
                                   onLeave: leave)
            case .gangChoose:
                GangChooseView(onLeave: leave)
            case .gangWaiting:
                GangWaitingView(onLeave: leave)
            case .gangAgreed:
                GangAgreedView(onLeave: leave)
            case .gangTimeUp:
                GangTimeUpView(onLeave: leave)
            case .guardianWake:
                RoleCallView(roleName: "حارس الحارة", onLeave: leave)
            case .guardianChoose:
                GuardianChooseView(onLeave: leave)
            case .guardianDone:
                GuardianDoneView(onLeave: leave)
            case .trackerWake:
                RoleCallView(roleName: "قصاص الأثر", onLeave: leave)
            case .trackerChoose:
                TrackerChooseView(onLeave: leave)
            case .trackerResult:
                TrackerResultView(onLeave: leave)
            case .nightOver:
                NightOverView(onLeave: leave)
            }
        }
        .environment(store)
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.easeInOut(duration: 0.25), value: store.phase)
        .onAppear { store.start() }
        .onChange(of: store.phase) { _, _ in
            // VoiceOver يبدأ يقرأ الشاشة الجديدة من أولها
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
        .fullScreenCover(isPresented: $showLeaveAlert) {
            SamrahDialog(title: "بتطلع من الجلسة؟",
                         message: "إذا طلعت ما تقدر ترجع لنفس الجولة") {
                GameButton(title: "أرجع للجلسة") {
                    showLeaveAlert = false
                }
                GameButton(title: "تأكيد المغادرة", style: .secondary) {
                    showLeaveAlert = false
                    NarratorPlayer.shared.stop()
                    onLeaveConfirmed()
                }
            }
        }
    }

    private func leave() { showLeaveAlert = true }
}

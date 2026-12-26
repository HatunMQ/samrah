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

    /// يرجع للشاشة اللي بعد دور العصابة (يربطها الفريق)
    private let onGangTurnFinished: () -> Void
    /// بعد تأكيد المغادرة (يربطها الفريق بشاشة "طلعت من الجلسة")
    private let onLeaveConfirmed: () -> Void

    /// تنفتح بعد "ابدأ اللعبة" في "اكتملت اللمّة"، مع جلسة الشبكة الحقيقية:
    ///   GameFlowView(session: networkSession, onGangTurnFinished: {...}, onLeaveConfirmed: {...})
    init(session: GameSessionService,
         onGangTurnFinished: @escaping () -> Void = {},
         onLeaveConfirmed: @escaping () -> Void = {}) {
        let store = GameStore(session: session)
        store.onGangTurnFinished = onGangTurnFinished
        _store = State(initialValue: store)
        self.onGangTurnFinished = onGangTurnFinished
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
                GangWakeView(onLeave: leave)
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

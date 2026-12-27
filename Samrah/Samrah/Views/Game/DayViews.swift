//
//  DayViews.swift
//  Samrah
//
//  شاشات النهار: طلع الصباح ← وش صار؟ ← النقاش ← التصويت ← النتيجة ← مين فاز؟
//

import SwiftUI

// MARK: - طلع الصباح

struct SunriseView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let onLeave: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("الجولة \(store.round.arabicDigits)")
                    .font(.samrahSmallButton)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .frame(minHeight: 45)
                    .glassEffect(.regular.tint(.samrahPurpleButton), in: .rect(cornerRadius: 19))
                Spacer()
                LeaveButton(action: onLeave)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 16)

            Spacer(minLength: 0)

            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 24) {
                        ScreenTitle(text: "طلع الصباح")
                        ScreenBody(text: "يا أهل الحارة عرفتو وش صار الليلة")
                    }
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                ContinueButton(title: "وش صار؟")
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 24)
            // Covers the bottom of the picture. Taller when the text is very large.
            .containerRelativeFrame(.vertical) { height, _ in
                height * (typeSize.isAccessibilitySize ? 0.65 : 0.5)
            }
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(Color.samrahPanel)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .foregroundStyle(Color.samrahText)
        .background {
            VStack(spacing: 0) {
                Image(decorative: "morning_city")
                    .resizable()
                    .scaledToFit()
                Spacer(minLength: 0)
            }
            .background(Color.samrahPanel)
            .ignoresSafeArea()
        }
    }
}

// MARK: - فلان طلع الليلة / ما أحد طلع

struct NightResultView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    // The gang chose me tonight
    private var iAmOut: Bool { store.nightResult == .playerOut(playerID: store.me.id) }

    private var title: String {
        if iAmOut { return "طلعت من اللعبة" }
        if case .playerOut(let playerID) = store.nightResult {
            return "\(store.name(of: playerID)) طلع الليلة"
        }
        return "ما أحد طلع"
    }

    private var subtitle: String {
        if iAmOut { return "العصابة اختارتك الليلة، تابع معهم بصمت ولا تكشف دورك" }
        switch store.nightResult {
        case .playerOut:    return "دوره يبقى سر لين تنتهي اللعبة"
        case .protected:    return "حارس الحارة حمى اللاعب المستهدف"
        case .nobodyChosen: return "العصابة ما اتفقت على أحد"
        }
    }

    var body: some View {
        GamePanelScreen(
            artName: "day_sun",
            fallbackSymbol: "sun.max.fill",
            round: store.round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            Spacer().frame(height: 24)
            ScreenBody(text: subtitle)
        } buttons: {
            ContinueButton(title: "متابعة")
        }
    }
}

// MARK: - وش سمعتوا؟

struct DiscussionView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "header_people",
            fallbackSymbol: "person.3.fill",
            timer: (store.timerText, store.secondsLeft),
            onLeave: onLeave
        ) {
            ScreenTitle(text: "وش سمعتوا؟")
            Spacer().frame(height: 24)
            if store.isOut {
                ScreenBody(text: "أنت طلعت من اللعبة، اسمع نقاشهم بصمت ولا تكشف دورك")
            } else {
                ScreenBody(text: "عندكم دقيقتين للنقاش كل واحد يقول مين يشك بالثاني وليه")
                ScreenBody(text: "خلصتوا قبل الوقت؟ اضغطوا تجاوز النقاش")
            }
            if store.skipCount > 0 {
                ScreenBody(text: store.skipText)
            }
        } buttons: {
            // Players who are out can't skip
            if !store.isOut {
                GameButton(title: store.hasSkipped ? ContinueButton.waitingTitle : "تجاوز النقاش",
                           isEnabled: !store.hasSkipped) {
                    store.skipDiscussion()
                }
            }
        }
    }
}

// MARK: - تشك في مين؟ / تعادل التصويت

struct VoteView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        PickPlayerView(
            title: store.isRevote ? "تعادل التصويت" : "انتهى النقاش تشك في مين؟",
            message: store.isRevote ? "صوّت مرّة ثانية بين المتعادلين فقط" : "صوتك سرّي اختر اسم واحد",
            artName: "header_people",
            fallbackSymbol: "person.3.fill",
            players: store.candidates,
            buttonTitle: "تأكيد التصويت",
            onConfirm: { store.confirmVote() },
            onLeave: onLeave
        )
    }
}

// MARK: - تم تسجيل صوتك / انتهى وقت التصويت

struct VoteDoneView: View {
    @Environment(GameStore.self) private var store
    var timedOut = false
    let onLeave: () -> Void

    private var title: String {
        if store.isOut { return "وقت التصويت" }
        return timedOut ? "انتهى وقت التصويت" : "تم تسجيل صوتك"
    }

    private var message: String {
        if store.isOut { return "أنت طلعت من اللعبة، تابع معهم بصمت" }
        return timedOut ? "ما تسجّل لك صوت هالمرّة"
                        : "ننتظر باقي الأصوات وترا مارح ينكشف تصويتك لأحد"
    }

    var body: some View {
        CardScreen(
            artName: "header_people",
            fallbackSymbol: "person.3.fill",
            buttonTitle: store.isReady ? ContinueButton.waitingTitle : "إظهار النتيجة",
            isButtonEnabled: store.votingIsOver && !store.isReady,
            onButton: { store.continueWithOthers() },
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            ScreenBody(text: message)
        }
    }
}

// MARK: - أهل الحارة طلّعوا فلان / ما أحد طلع

struct VoteResultView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    // The others voted me out
    private var iAmOut: Bool { store.voteResult == .playerOut(playerID: store.me.id) }

    private var title: String {
        if iAmOut { return "أهل الحارة طلّعوك" }
        if case .playerOut(let playerID) = store.voteResult {
            return "أهل الحارة طلّعوا \(store.name(of: playerID))"
        }
        return "ما أحد طلع"
    }

    private var message: String {
        if iAmOut { return "طلعت من اللعبة، تابع معهم بصمت ولا تكشف دورك" }
        switch store.voteResult {
        case .playerOut:   return "ماراح نكشف الدور إلا في النهاية"
        case .tie:         return "تعادلت الأصوات مرّة ثانية"
        case .nobodyVoted: return "ما أحد صوّت هالمرّة"
        }
    }

    private var someoneIsOut: Bool {
        if case .playerOut = store.voteResult { return true }
        return false
    }

    var body: some View {
        CardScreen(
            artName: someoneIsOut ? "header_people" : "night_moon",
            fallbackSymbol: someoneIsOut ? "person.3.fill" : "moon.stars.fill",
            buttonTitle: store.isReady ? ContinueButton.waitingTitle : "متابعة",
            isButtonEnabled: !store.isReady,
            onButton: { store.continueWithOthers() },
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            ScreenBody(text: message)
        }
    }
}

// MARK: - مين فاز؟

struct GameOverView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let onHome: () -> Void

    // MARK: - Which side won

    private var gangWon: Bool { store.winner == .gang }

    private var title: String {
        gangWon ? "فازت العصابة!" : "فازوا أهل الحارة!"
    }

    private var message: String {
        gangWon
            ? "ياساتر سيطرت العصابة على الحارة\nهذي أدوار الجميع"
            : "رجع الأمان للحارة!\nهذي أدوار الجميع"
    }

    // MARK: - Players and their roles

    private var cards: [PlayerCardItem] {
        store.finalPlayers.map { item in
            PlayerCardItem(name: item.player.name,
                           avatar: item.player.avatar,
                           subtitle: roleName(item.role))
        }
    }

    private func roleName(_ role: Role) -> String {
        switch role {
        case .gang:     return "عصابة الحارة"
        case .guardian: return "الحارس"
        case .tracker:  return "قصّاص الأثر"
        case .citizen:  return "من أهل الحارة"
        }
    }

    // MARK: - Screen

    var body: some View {
        PanelScreen {
            VStack(spacing: 8) {
                Text("نهاية اللعبة")
                    .font(.samrahSmallButton)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 42)

                // Hidden with very large text to leave room for the buttons
                if !typeSize.isAccessibilitySize {
                    ArtImage(name: "trophy", fallbackSymbol: "trophy.fill")
                }
            }
            .padding(.top, 20)
        } content: {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 16) {
                        ScreenTitle(text: title)
                        ScreenBody(text: message)
                        PlayersGrid(players: cards)
                    }
                    .padding(.top, 12)
                }
                .scrollBounceBehavior(.basedOnSize)

                if store.canPlayAgain {
                    ContinueButton(title: "نلعب مرّة ثانية")
                } else {
                    ScreenBody(text: "تحتاجون \(RoleRules.minPlayers.arabicDigits) لاعبين على الأقل عشان تلعبون مرّة ثانية")
                }
                GameButton(title: "الرئيسية", style: .secondary, action: onHome)
            }
        }
    }
}

// MARK: - زر المتابعة

// Waits for the other players, so all phones move together
struct ContinueButton: View {
    static let waitingTitle = "ننتظر الباقين..."

    @Environment(GameStore.self) private var store
    let title: String

    var body: some View {
        GameButton(title: store.isReady ? Self.waitingTitle : title,
                   isEnabled: !store.isReady) {
            store.continueWithOthers()
        }
    }
}

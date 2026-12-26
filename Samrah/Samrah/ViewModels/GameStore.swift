//
//  GameStore.swift
//  Samrah
//
//  عقل اللعبة على جوال كل لاعب: يعرف إحنا في أي شاشة، ويشغّل صوت الراوي والاهتزاز،
//  ويكلّم طبقة الاتصال (GameSessionService). الحسابات نفسها عند المضيف.
//

import SwiftUI
import Observation
import UIKit

@Observable
final class GameStore {

    /// Change to true if several phones narrating together sound like an echo
    private static let onlyHostNarrates = false

    // MARK: - الحالة

    private(set) var phase: GamePhase = .storyIntro
    var round: Int = 1

    // اتفاق العصابة
    private(set) var myChoice: Player?
    /// اختيارات ربعي في العصابة (رقم اللاعب ← اللي اختاره)
    private(set) var partnerChoices: [String: Player] = [:]
    private(set) var agreedTarget: Player?
    private(set) var secondsLeft: Int = 30

    // MARK: - الاتصال

    @ObservationIgnored let session: GameSessionService
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var hasConfirmed = false
    @ObservationIgnored private var hasStarted = false

    init(session: GameSessionService) {
        self.session = session
    }

    // MARK: - معلومات اللاعب

    var me: Player { session.me }
    var myRole: Role { session.myAssignment.role }
    var gangPartners: [Player] { session.myAssignment.gangPartners }
    var isSoloGang: Bool { gangPartners.isEmpty }
    var chooseDuration: Int { session.gangChooseDuration }

    /// اللي تقدر العصابة تختار منهم (الكل إلا أنا)
    var choosablePlayers: [Player] { session.players.filter { $0 != me } }

    // MARK: - التنقل بين الشاشات

    /// ينقل لشاشة ثانية ويشغّل صوتها. يرجّع مدة الصوت.
    @discardableResult
    func go(to newPhase: GamePhase) -> TimeInterval {
        advanceTask?.cancel()
        phase = newPhase
        return narrate(for: newPhase)
    }

    /// تبدأ اللعبة من أول شاشة
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        listenToSession()
        go(to: .storyIntro)
    }

    private func listenToSession() {
        session.onNightStarted = { [weak self] in
            self?.beginNight()
        }
        session.onGangChoicesChanged = { [weak self] update in
            self?.gangChoicesChanged(update)
        }
        session.onGangResult = { [weak self] result in
            self?.gangResultArrived(result)
        }
    }

    // سرد القصة ← ندخل الحارة
    func enterNeighborhood() {
        Haptics.privateMessage()
        go(to: .rolePrivateMessage)
    }

    // عندك رسالة خاصة ← جاهز، اسمع الرسالة
    func listenToRole() {
        go(to: .roleReveal)
    }

    // اختبر الصوت أول
    func testSound() {
        NarratorPlayer.shared.play(.soundTest)
    }

    // فهمت دوري ← ننتظر الباقين
    func roleUnderstood() {
        go(to: .roleWaiting)
        session.sendRoleUnderstood()
    }

    // المضيف: الكل جاهز ← حلّ الليل
    private func beginNight() {
        let duration = go(to: .nightStart)
        // ننتقل لدور العصابة بعد ما يخلص الراوي.
        scheduleAdvance(after: max(duration, 3) + 1) { [weak self] in
            guard let self else { return }
            let wakeDuration = self.go(to: .gangWake)
            self.gangWakeArrived(after: wakeDuration)
        }
    }

    private func gangWakeArrived(after wakeDuration: TimeInterval) {
        guard myRole == .gang else { return } // الباقين ينتظرون
        scheduleAdvance(after: max(wakeDuration, 2) + 0.5) { [weak self] in
            Haptics.privateMessage()
            self?.go(to: .gangPrivateMessage)
        }
    }

    // رسالة العصابة ← جاهز، اسمع الرسالة ← مين تختارون؟
    func listenToGangMessage() {
        myChoice = nil
        partnerChoices = [:]
        agreedTarget = nil
        hasConfirmed = false
        go(to: .gangChoose)
        startTimer()
        session.startGangRound()
    }

    // إعادة النداء
    func replayNarration() {
        NarratorPlayer.shared.replay()
    }

    // MARK: - اتفاق العصابة

    func select(_ player: Player) {
        myChoice = player
        Haptics.selection()
    }

    func confirmChoice() {
        guard let myChoice else { return }
        hasConfirmed = true
        // لو العصابة واحد بس، ما فيه "بانتظار الاتفاق"، المضيف يرد "اتفقتوا" على طول
        if !isSoloGang {
            go(to: .gangWaiting)
        }
        session.sendGangChoice(GangChoice(playerID: me.id, targetID: myChoice.id))
        if phase == .gangWaiting { announce(waitingText) }
    }

    func changeChoice() {
        hasConfirmed = false
        phase = .gangChoose   // بدون ما يعيد شرح الراوي
    }

    private func gangChoicesChanged(_ update: GangChoicesUpdate) {
        let partnerIDs = Set(gangPartners.map(\.id))
        var newChoices: [String: Player] = [:]
        for (playerID, targetID) in update.choices where partnerIDs.contains(playerID) {
            if let target = player(withID: targetID) { newChoices[playerID] = target }
        }
        // VoiceOver يقول اللي تغير بس
        for (partnerID, target) in newChoices where partnerChoices[partnerID] != target {
            if let partner = player(withID: partnerID) {
                announce("\(partner.name) اختار \(target.name)")
            }
        }
        partnerChoices = newChoices
    }

    private func gangResultArrived(_ result: GangResult) {
        guard [.gangChoose, .gangWaiting].contains(phase) else { return }
        stopTimer()
        switch result {
        case .agreed(let targetID):
            agreedTarget = player(withID: targetID)
            Haptics.success()
            go(to: .gangAgreed)
        case .timeUp:
            Haptics.failure()
            go(to: .gangTimeUp)
        }
    }

    /// هنا يخلص دور العصابة. اللي بعده (الحارس، القصّاص، الصبح...) يربطونه الفريق.
    @ObservationIgnored var onGangTurnFinished: (() -> Void)?

    // اتفقتوا ← إخفاء الاختيار
    func hideChoice() {
        NarratorPlayer.shared.stop()
        onGangTurnFinished?()
    }

    // انتهى الوقت ← متابعة
    func continueAfterTimeUp() {
        NarratorPlayer.shared.stop()
        onGangTurnFinished?()
    }

    /// هل فيه أحد من ربعي اختار هاللاعب؟ (للعرض في الشبكة)
    func partnersWhoChose(_ player: Player) -> [Player] {
        gangPartners.filter { partnerChoices[$0.id] == player }
    }

    var waitingText: String {
        var parts = ["اختيارك \(myChoice?.name ?? "—")"]
        for partner in gangPartners {
            if let choice = partnerChoices[partner.id] {
                parts.append("\(partner.name) اختار \(choice.name)")
            } else {
                parts.append("\(partner.name) ما اختار للحين")
            }
        }
        return parts.joined(separator: "، ")
    }

    private func player(withID id: String) -> Player? {
        session.players.first { $0.id == id }
    }

    // MARK: - العداد (للعرض بس، العداد الحقيقي عند المضيف)

    private func startTimer() {
        stopTimer()
        secondsLeft = chooseDuration
        timerTask = Task { @MainActor [weak self] in
            while let self, self.secondsLeft > 0 {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                self.secondsLeft -= 1
                if self.secondsLeft == 10 { self.announce("باقي عشر ثواني") }
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    var timerText: String {
        String(format: "00:%02ld", secondsLeft)
    }

    // MARK: - الصوت و VoiceOver

    /// Public narration: the whole room hears it
    private func narrateToRoom(_ key: AudioKey) -> TimeInterval {
        let isMuted = Self.onlyHostNarrates && !session.isHost
        return NarratorPlayer.shared.play(key, muted: isMuted)
    }

    @discardableResult
    private func narrate(for phase: GamePhase) -> TimeInterval {
        let narrator = NarratorPlayer.shared
        switch phase {
        case .storyIntro:          return narrateToRoom(.storyIntro)
        case .rolePrivateMessage:  return narrator.play(.privateMessage)
        case .roleReveal:          return narrator.play(roleAudio)
        case .roleWaiting:
            // Stops the secret role audio as soon as the player continues
            narrator.stop()
            return 0
        case .nightStart:          return narrateToRoom(round == 1 ? .nightFirst : .nightStart)
        case .gangWake:            return narrateToRoom(.gangWake)
        case .gangPrivateMessage:  return 0   // ما لها صوت خاص
        case .gangChoose:
            // شرح الاختيار أول ليلة بس
            return round == 1 ? narrator.play(.gangChooseFirst) : 0
        case .gangWaiting:         return 0
        // الشاشتين هذي هم "وقت نوم العصابة"
        case .gangAgreed:          return narrator.play(.gangSleep)
        case .gangTimeUp:          return narrator.play(.gangSleep)
        }
    }

    private var roleAudio: AudioKey {
        switch myRole {
        case .gang:     return .roleGang
        case .guardian: return .roleGuardian
        case .tracker:  return .roleTracker
        case .citizen:  return .roleCitizen
        }
    }

    /// يخلي VoiceOver يقول جملة فوراً (للتحديثات المهمة)
    func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func scheduleAdvance(after seconds: Double, _ action: @escaping () -> Void) {
        advanceTask?.cancel()
        advanceTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            if Task.isCancelled { return }
            action()
        }
    }
}

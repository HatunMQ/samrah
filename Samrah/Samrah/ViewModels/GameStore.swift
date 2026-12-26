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
    private(set) var secondsLeft: Int = 30

    /// The player I picked: as a gang member, guardian, or tracker
    private(set) var myChoice: Player?

    // اتفاق العصابة
    /// اختيارات ربعي في العصابة (رقم اللاعب ← اللي اختاره)
    private(set) var partnerChoices: [String: Player] = [:]
    private(set) var agreedTarget: Player?

    // الحارس وقصّاص الأثر
    /// The guardian can't protect this player two nights in a row
    private(set) var lastProtected: Player?
    private(set) var inspectedIsGang = false

    // نهاية الليل
    private(set) var victim: Player?

    // MARK: - الاتصال

    @ObservationIgnored let session: GameSessionService
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var protectedTonight: Player?

    init(session: GameSessionService) {
        self.session = session
    }

    // MARK: - معلومات اللاعب

    var me: Player { session.me }
    var myRole: Role { session.myAssignment.role }
    var gangPartners: [Player] { session.myAssignment.gangPartners }
    var isSoloGang: Bool { gangPartners.isEmpty }
    var chooseDuration: Int { session.gangChooseDuration }

    var allPlayers: [Player] { session.players }
    /// الكل إلا أنا
    var choosablePlayers: [Player] { session.players.filter { $0 != me } }

    // MARK: - رسايل المضيف

    /// تبدأ اللعبة من أول شاشة
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        session.onMessage = { [weak self] message in
            self?.receive(message)
        }
        go(to: .storyIntro)
    }

    private func receive(_ message: GameMessage) {
        switch message {
        case .nightStarted:
            beginNight()
        case .gangChoicesUpdate(let update):
            gangChoicesChanged(update)
        case .gangResult(let result):
            gangResultArrived(result)
        case .gangSleep:
            // Everyone hears it, so the sound doesn't reveal the gang
            narrateToRoom(.gangSleep)
        case .turnStarted(let role):
            beginTurn(of: role)
        case .trackerResult(let isGang):
            inspectedIsGang = isGang
            go(to: .trackerResult)
        case .nightEnded(let victimID):
            endNight(victimID: victimID)
        case .roleAssignment, .roleUnderstood, .gangRoundStarted,
             .gangChoice, .guardianChoice, .trackerChoice:
            break // Not for this screen
        }
    }

    // MARK: - التنقل بين الشاشات

    /// ينقل لشاشة ثانية ويشغّل صوتها. يرجّع مدة الصوت.
    @discardableResult
    func go(to newPhase: GamePhase) -> TimeInterval {
        advanceTask?.cancel()
        phase = newPhase
        return narrate(for: newPhase)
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
        session.sendToHost(.roleUnderstood)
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
        go(to: .gangChoose)
        startTimer(seconds: chooseDuration)
        session.sendToHost(.gangRoundStarted(playerID: me.id))
    }

    // إعادة النداء
    func replayNarration() {
        NarratorPlayer.shared.replay()
    }

    func select(_ player: Player) {
        myChoice = player
        Haptics.selection()
    }

    // MARK: - اتفاق العصابة

    func confirmChoice() {
        guard let myChoice else { return }
        // لو العصابة واحد بس، ما فيه "بانتظار الاتفاق"، المضيف يرد "اتفقتوا" على طول
        if !isSoloGang {
            go(to: .gangWaiting)
        }
        session.sendToHost(.gangChoice(GangChoice(playerID: me.id, targetID: myChoice.id)))
        if phase == .gangWaiting { announce(waitingText) }
    }

    func changeChoice() {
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

    // اتفقتوا ← إخفاء الاختيار
    func hideChoice() {
        phase = .gangWake
    }

    // انتهى الوقت ← متابعة
    func continueAfterTimeUp() {
        phase = .gangWake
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

    // MARK: - الحارس وقصّاص الأثر

    /// Everyone sees whose turn it is, then only that player gets the choose screen
    private func beginTurn(of role: Role) {
        stopTimer()
        myChoice = nil
        let isGuardian = role == .guardian
        let duration = go(to: isGuardian ? .guardianWake : .trackerWake)

        guard myRole == role else { return } // الباقين ينتظرون
        scheduleAdvance(after: max(duration, 2) + 0.5) { [weak self] in
            guard let self else { return }
            Haptics.privateMessage()
            self.go(to: isGuardian ? .guardianChoose : .trackerChoose)
            self.startTimer(seconds: self.session.soloChooseDuration)
        }
    }

    func confirmProtection() {
        guard let myChoice else { return }
        stopTimer()
        protectedTonight = myChoice
        session.sendToHost(.guardianChoice(targetID: myChoice.id))
        Haptics.success()
        go(to: .guardianDone)
    }

    // تمت الحماية ← إخفاء الاختيار
    func hideProtection() {
        phase = .guardianWake
    }

    /// The host replies with the result
    func confirmInspection() {
        guard let myChoice else { return }
        stopTimer()
        session.sendToHost(.trackerChoice(targetID: myChoice.id))
    }

    // نتيجة الفحص ← إخفاء النتيجة
    func hideInspection() {
        NarratorPlayer.shared.stop()
        phase = .trackerWake
    }

    // MARK: - نهاية الليل

    private func endNight(victimID: String?) {
        stopTimer()
        lastProtected = protectedTonight
        protectedTonight = nil
        victim = victimID.flatMap { player(withID: $0) }
        go(to: .nightOver)
    }

    // MARK: - العداد (للعرض بس، العداد الحقيقي عند المضيف)

    private func startTimer(seconds: Int) {
        stopTimer()
        secondsLeft = seconds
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
    @discardableResult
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
        case .nightStart:          return narrateToRoom(round == 1 ? .nightFirst : .nightStart)
        case .gangWake:            return narrateToRoom(.gangWake)
        case .gangChoose:
            // شرح الاختيار أول ليلة بس
            return round == 1 ? narrator.play(.gangChooseFirst) : 0
        case .guardianWake:        return narrateToRoom(.guardianWake)
        case .trackerWake:         return narrateToRoom(.trackerWake)
        case .trackerResult:       return narrator.play(inspectedIsGang ? .trackerRight : .trackerWrong)
        // Silent screens. Stops any secret audio that is still playing.
        case .roleWaiting, .gangPrivateMessage, .gangWaiting, .gangAgreed, .gangTimeUp,
             .guardianChoose, .guardianDone, .trackerChoose, .nightOver:
            narrator.stop()
            return 0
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

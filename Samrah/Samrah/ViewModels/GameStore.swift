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

    /// The room hears Fahd from the host's phone only. Change to false to hear him from every phone.
    private static let onlyHostNarrates = false

    // MARK: - الحالة

    private(set) var phase: GamePhase = .storyIntro
    var round: Int = 1
    private(set) var secondsLeft: Int = 30

    /// The player I picked: as a gang member, guardian, or tracker, or in the vote
    private(set) var myChoice: Player?

    // اتفاق العصابة
    /// اختيارات ربعي في العصابة (رقم اللاعب ← اللي اختاره)
    private(set) var partnerChoices: [String: Player] = [:]
    private(set) var agreedTarget: Player?

    // الحارس وقصّاص الأثر
    /// The guardian can't protect this player two nights in a row
    private(set) var lastProtected: Player?
    private(set) var inspectedIsGang = false

    // النهار
    /// Players who are out of the game
    private(set) var outIDs: Set<String> = []
    private(set) var nightResult: NightResult = .nobodyChosen
    /// I want to vote before the discussion time is up
    private(set) var hasSkipped = false
    private(set) var skipCount = 0
    private(set) var skipTotal = 0
    private(set) var candidates: [Player] = []
    private(set) var isRevote = false
    private(set) var votingIsOver = false
    private(set) var voteResult: VoteResult = .nobodyVoted
    /// I pressed the button and wait for the others
    private(set) var isReady = false

    // نهاية اللعبة
    private(set) var winner: Role = .citizen
    private(set) var finalPlayers: [FinalPlayer] = []
    var canPlayAgain: Bool { allPlayers.count >= RoleRules.minPlayers }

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
    var gangPartners: [Player] {
        session.myAssignment.gangPartners.filter { !outIDs.contains($0.id) }
    }
    var isSoloGang: Bool { gangPartners.isEmpty }
    var chooseDuration: Int { session.gangChooseDuration }

    /// True after I'm out. I follow the game but can't choose or vote.
    var isOut: Bool { outIDs.contains(me.id) }

    var allPlayers: [Player] { session.players }
    var livingPlayers: [Player] { session.players.filter { !outIDs.contains($0.id) } }
    /// الكل إلا أنا
    var choosablePlayers: [Player] { livingPlayers.filter { $0 != me } }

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
        case .nightStarted(let round):
            self.round = round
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
        case .nightEnded(let result):
            endNight(result)
        case .showNightResult:
            go(to: .nightResult)
        case .discussionStarted:
            hasSkipped = false
            skipCount = 0
            let duration = go(to: .discussion)
            startTimer(seconds: GameTimes.discussion, after: duration)
        case .discussionSkips(let count, let total):
            skipCount = count
            skipTotal = total
            if count > 0 { announce(skipText) }
        case .votingStarted(let candidateIDs, let isRevote):
            beginVoting(between: candidateIDs, isRevote: isRevote)
        case .votingEnded:
            endVoting()
        case .voteEnded(let result):
            voteResultArrived(result)
        case .gameEnded(let winner, let players):
            stopTimer()
            self.winner = winner
            finalPlayers = players
            go(to: .gameOver)
        case .gameRestarted:
            restart()
        case .roleAssignment, .roleUnderstood, .ready, .gangRoundStarted,
             .gangChoice, .guardianChoice, .trackerChoice, .skipDiscussion, .vote:
            break // Not for this screen
        }
    }

    // MARK: - التنقل بين الشاشات

    /// ينقل لشاشة ثانية ويشغّل صوتها. يرجّع مدة الصوت.
    @discardableResult
    func go(to newPhase: GamePhase) -> TimeInterval {
        advanceTask?.cancel()
        isReady = false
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
        guard myRole == .gang, !isOut else { return } // الباقين ينتظرون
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

    // إيقاف الصوت
    func stopNarration() {
        NarratorPlayer.shared.silence()
    }

    var isNarratorPlaying: Bool { NarratorPlayer.shared.isPlaying }

    /// This phone has a public sound the player can play or stop now
    var canControlNarrator: Bool {
        NarratorPlayer.shared.canReplay && (!isNarratorPlaying || canStopNarrator)
    }

    // The whole room depends on the host's phone for these calls
    private var canStopNarrator: Bool {
        guard session.isHost, !NarratorPlayer.shared.usesHeadphones else { return true }
        return ![.nightStart, .gangWake, .guardianWake, .trackerWake, .voteChoose, .voteDone].contains(phase)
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
        guard [.gangPrivateMessage, .gangChoose, .gangWaiting].contains(phase) else { return }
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

        guard myRole == role, !isOut else { return } // الباقين ينتظرون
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

    private func endNight(_ result: NightResult) {
        stopTimer()
        lastProtected = protectedTonight
        protectedTonight = nil
        nightResult = result
        if case .playerOut(let playerID) = result { outIDs.insert(playerID) }
        go(to: .sunrise)
    }

    // وش صار؟ / متابعة / إظهار النتيجة ← ننتظر الباقين
    /// The host moves all phones together, once everyone pressed the button
    func continueWithOthers() {
        isReady = true
        session.sendToHost(.ready)
    }

    // MARK: - النقاش

    // تجاوز النقاش
    /// The vote starts once more than half of the players press it
    func skipDiscussion() {
        hasSkipped = true
        session.sendToHost(.skipDiscussion)
    }

    var skipText: String {
        "\(skipCount.arabicDigits) من \(skipTotal.arabicDigits) يبون يبدأ التصويت"
    }

    // MARK: - التصويت

    private func beginVoting(between candidateIDs: [String], isRevote: Bool) {
        stopTimer()
        myChoice = nil
        votingIsOver = false
        self.isRevote = isRevote
        // I can't vote for myself
        candidates = choosablePlayers.filter { candidateIDs.contains($0.id) }

        if isOut {
            // Players who are out wait for the result. The host's phone still tells the room.
            go(to: .voteDone)
            narrateToRoom(isRevote ? .voteAgain : .voting)
        } else {
            let duration = go(to: .voteChoose)
            startTimer(seconds: GameTimes.vote, after: duration)
        }
    }

    func confirmVote() {
        guard let myChoice else { return }
        stopTimer()
        session.sendToHost(.vote(targetID: myChoice.id))
        Haptics.success()
        go(to: .voteDone)
    }

    private func endVoting() {
        stopTimer()
        votingIsOver = true
        if phase == .voteChoose {
            Haptics.failure()
            go(to: .voteTimeUp)
        }
    }

    private func voteResultArrived(_ result: VoteResult) {
        voteResult = result
        if case .playerOut(let playerID) = result { outIDs.insert(playerID) }
        go(to: .voteResult)
    }

    /// The name of a player who is out. They may have left the session.
    func name(of playerID: String) -> String {
        player(withID: playerID)?.name ?? "لاعب"
    }

    // MARK: - نلعب مرّة ثانية

    /// My new role has already arrived
    private func restart() {
        stopTimer()
        round = 1
        outIDs = []
        myChoice = nil
        lastProtected = nil
        protectedTonight = nil
        go(to: .storyIntro)
    }

    // MARK: - العداد (للعرض بس، العداد الحقيقي عند المضيف)

    /// Starts counting once the narrator finishes, if there is a delay
    private func startTimer(seconds: Int, after delay: TimeInterval = 0) {
        stopTimer()
        secondsLeft = seconds
        timerTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            if Task.isCancelled { return }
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
        String(format: "%02ld:%02ld", secondsLeft / 60, secondsLeft % 60)
    }

    // MARK: - الصوت و VoiceOver

    /// Public narration: the room hears it from the host. Other players can turn it on themselves.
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
        case .rolePrivateMessage:  return narrateToRoom(.privateMessage)
        case .roleReveal:          return narrator.play(roleAudio)
        case .nightStart:          return narrateToRoom(round == 1 ? .nightFirst : .nightStart)
        case .gangWake:            return narrateToRoom(.gangWake)
        case .gangChoose:
            // شرح الاختيار أول ليلة بس
            return round == 1 ? narrator.play(.gangChooseFirst) : 0
        case .guardianWake:        return narrateToRoom(.guardianWake)
        case .trackerWake:         return narrateToRoom(.trackerWake)
        case .trackerResult:       return narrator.play(inspectedIsGang ? .trackerRight : .trackerWrong)
        case .sunrise:             return narrateToRoom(.morning)
        case .nightResult:
            if case .playerOut = nightResult { return narrateToRoom(.nightResult) }
            return narrateToRoom(.noOneOut)
        case .discussion:          return narrateToRoom(.discussion)
        case .voteChoose:          return narrateToRoom(isRevote ? .voteAgain : .voting)
        case .voteResult:
            switch voteResult {
            case .playerOut:       return narrateToRoom(.votedOut)
            case .tie:             return narrateToRoom(.tie)
            case .nobodyVoted:     return narrateToRoom(.noOneOut)
            }
        case .gameOver:            return narrateToRoom(winner == .gang ? .gangWins : .citizensWin)
        // Fahd may still be telling the room to vote
        case .voteDone:            return 0
        // Silent screens. Stops any secret audio that is still playing.
        case .roleWaiting, .gangPrivateMessage, .gangWaiting, .gangAgreed, .gangTimeUp,
             .guardianChoose, .guardianDone, .trackerChoose, .voteTimeUp:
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

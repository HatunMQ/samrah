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

    /// Fahd's public voice plays from this phone.
    /// Starts on for the phone the host chose, unless its settings turn him off.
    private var isFahdOn = false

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
    /// The role that just finished its turn. Every phone shows it.
    private(set) var sleepingRole: Role = .gang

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
    var partnerNames: String { gangPartners.map(\.name).joined(separator: " و") }
    var chooseDuration: Int { session.gangChooseDuration }

    /// True after I'm out. I follow the game but can't choose or vote.
    var isOut: Bool { outIDs.contains(me.id) }

    var allPlayers: [Player] { session.players }
    var livingPlayers: [Player] { session.players.filter { !outIDs.contains($0.id) } }
    /// الكل إلا أنا
    var choosablePlayers: [Player] { livingPlayers.filter { $0 != me } }
    /// The gang can't choose its own members
    var gangTargets: [Player] { choosablePlayers.filter { !gangPartners.contains($0) } }

    // MARK: - رسايل المضيف

    /// تبدأ اللعبة من أول شاشة
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        isFahdOn = session.narratorID == me.id && SettingsStore().isOn(.narrator)
        session.onMessage = { [weak self] message in
            self?.receive(message)
        }

        tellStory()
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
        case .turnStarted(let role):
            beginTurn(of: role)
        case .turnEnded(let role):
            stopTimer()
            sleepingRole = role
            go(to: .asleep)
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
            Haptics.success()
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
        let duration = narrate(for: newPhase)
        autoHideIfNeeded(newPhase, after: duration)
        return duration
    }

    // MARK: - الشاشات اللي تختفي لحالها

    /// كم ثانية تبقى الشاشة بعد ما VoiceOver يخلص قراءة النتيجة
    static let hideDelay: TimeInterval = 2

    /// Result screens have no button. VoiceOver reads the result,
    /// then the screen waits 2 seconds and hides by itself.
    private func autoHideIfNeeded(_ phase: GamePhase, after narration: TimeInterval) {
        let message: String
        let hide: () -> Void
        switch phase {
        case .gangAgreed:
            let target = agreedTarget?.name ?? ""
            message = isSoloGang ? "تم الاختيار، اختيارك \(target)" : "اتفقتوا، اختياركم \(target)"
            hide = { [weak self] in self?.hideChoice() }
        case .gangTimeUp:
            message = isSoloGang
                ? "انتهى الوقت، ما اخترت أحد، فما أحد يطلع الليلة"
                : "انتهى الوقت، ما اتفقتوا على أحد، فما أحد يطلع الليلة"
            hide = { [weak self] in self?.continueAfterTimeUp() }
        case .guardianDone:
            message = "تمت الحماية، اختيارك \(myChoice?.name ?? "")"
            hide = { [weak self] in self?.hideProtection() }
        case .trackerResult:
            let team = inspectedIsGang ? "العصابة" : "أهل الحارة"
            message = "نتيجة الفحص: \(myChoice?.name ?? "") من \(team)"
            hide = { [weak self] in self?.hideInspection() }
        default:
            return
        }

        let readingTime = UIAccessibility.isVoiceOverRunning ? Self.readingTime(of: message) : 0
        // ننتظر الراوي يخلص، وثانية لين VoiceOver يقرأ العنوان، وبعدين يقرأ النتيجة
        scheduleAdvance(after: narration + 1) { [weak self] in
            guard let self else { return }
            self.announce(message)
            self.scheduleAdvance(after: readingTime + Self.hideDelay, hide)
        }
    }

    /// تقريباً كم ياخذ VoiceOver عشان يقرأ الجملة
    private static func readingTime(of text: String) -> TimeInterval {
        Double(text.count) / 10 + 0.5
    }

    /// The story ends for everyone at the same time
    private func tellStory() {
        let duration = go(to: .storyIntro)
        scheduleAdvance(after: max(duration, 12) + 1) { [weak self] in
            self?.enterNeighborhood()
        }
    }

    // سرد القصة ← عندك رسالة خاصة
    private func enterNeighborhood() {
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

    /// Back to the screen everyone else sees, with the same button for Fahd's voice
    private func returnToRoom(_ roomPhase: GamePhase, sound: AudioKey) {
        phase = roomPhase
        // Loads the sound without playing it
        NarratorPlayer.shared.play(sound, muted: true)
    }

    // المضيف: الكل جاهز ← حلّ الليل
    private func beginNight() {
        // Every phone taps. At night no phone vibrates alone, or it would give its player away.
        Haptics.privateMessage()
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
            self?.beginGangChoice()
        }
    }

    // جاء دور العصابة ← مين تختارون؟
    private func beginGangChoice() {
        myChoice = nil
        partnerChoices = [:]
        agreedTarget = nil
        go(to: .gangChoose)
        startTimer(seconds: chooseDuration)
        session.sendToHost(.gangRoundStarted(playerID: me.id))
    }

    // إعادة صوت فهد
    /// Keeps playing on the next screens too
    func replayNarration() {
        isFahdOn = true
        NarratorPlayer.shared.replay()
    }

    // إيقاف صوت فهد
    /// Stays off on the next screens too. Secret messages still play.
    func stopNarration() {
        isFahdOn = false
        NarratorPlayer.shared.silence()
    }

    var isNarratorPlaying: Bool { NarratorPlayer.shared.isPlaying }

    /// This screen has a public sound the player can play or stop
    var canControlNarrator: Bool { phase != .gameOver && NarratorPlayer.shared.canReplay }

    /// The phone is at the player's ear for a secret message
    var isHearingSecret: Bool {
        switch phase {
        case .rolePrivateMessage, .roleReveal, .trackerResult:
            return true
        default:
            return false
        }
    }

    func select(_ player: Player) {
        myChoice = player
        // Only by day, when everyone is choosing
        if phase == .voteChoose { Haptics.selection() }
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
        phase = .gangChoose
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
            go(to: .gangAgreed)
        case .timeUp:
            go(to: .gangTimeUp)
        }
    }

    // اتفقتوا ← تختفي لحالها
    func hideChoice() {
        returnToRoom(.gangWake, sound: .gangWake)
    }

    // انتهى الوقت ← تختفي لحالها
    func continueAfterTimeUp() {
        returnToRoom(.gangWake, sound: .gangWake)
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
            self.go(to: isGuardian ? .guardianChoose : .trackerChoose)
            self.startTimer(seconds: self.session.soloChooseDuration)
        }
    }

    func confirmProtection() {
        guard let myChoice else { return }
        stopTimer()
        protectedTonight = myChoice
        session.sendToHost(.guardianChoice(targetID: myChoice.id))
        go(to: .guardianDone)
    }

    // تمت الحماية ← تختفي لحالها
    func hideProtection() {
        returnToRoom(.guardianWake, sound: .guardianWake)
    }

    /// The host replies with the result
    func confirmInspection() {
        guard let myChoice else { return }
        stopTimer()
        session.sendToHost(.trackerChoice(targetID: myChoice.id))
    }

    // نتيجة الفحص ← تختفي لحالها
    func hideInspection() {
        returnToRoom(.trackerWake, sound: .trackerWake)
    }

    // MARK: - نهاية الليل

    private func endNight(_ result: NightResult) {
        // Every phone taps, so everyone knows the night is over
        Haptics.privateMessage()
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
        self.isRevote = isRevote
        // I can't vote for myself
        candidates = choosablePlayers.filter { candidateIDs.contains($0.id) }

        if isOut {
            // Players who are out wait for the result. Their phone may still tell the room.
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
        tellStory()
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

    /// Public narration: plays from the chosen phone, and from any player who turned it on
    @discardableResult
    private func narrateToRoom(_ key: AudioKey) -> TimeInterval {
        NarratorPlayer.shared.play(key, muted: !isFahdOn)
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
        case .guardianWake:        return narrateToRoom(.guardianWake)
        case .trackerWake:         return narrateToRoom(.trackerWake)
        case .trackerResult:       return narrator.play(inspectedIsGang ? .trackerRight : .trackerWrong)
        case .asleep:              return narrateToRoom(.sleep(of: sleepingRole))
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
            case .nobodyVoted:     return narrateToRoom(.noVotes)
            }
        case .gameOver:
            narrator.playWin(winner == .gang ? .gangWins : .citizensWin, muted: !isFahdOn)
            return 0
        // Fahd may still be telling the room to vote
        case .voteDone:            return 0
        // Silent screens. Stops any secret audio that is still playing.
        case .roleWaiting, .gangChoose, .gangWaiting, .gangAgreed, .gangTimeUp,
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

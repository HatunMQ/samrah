//
//  GameHostEngine.swift
//  Samrah
//
//  عقل المضيف: يشتغل على جوال اللي سوّى الجلسة بس.
//  يوزّع الأدوار، ويمشّي الليل والنهار، ويحسب الأصوات، ويرسل النتايج.
//  المضيف نفسه يلعب عادي ولا يشوف أدوار غيره (الشاشات ما تعرض إلا دوره).
//  الربط مع الشبكة موجود في NetworkGameSession.swift
//

import Foundation

final class GameHostEngine {

    let players: [Player]
    let gangChooseDuration: Int
    let soloChooseDuration: Int

    /// يرسل رسالة لمجموعة لاعبين (بأرقامهم)
    private let send: (GameMessage, [String]) -> Void

    private var assignments: [RoleAssignment] = []
    private var gameTask: Task<Void, Never>?
    private var round = 0
    // False once someone wins
    private var isRunning = false

    // Phones still connected, and players who are out of the game
    private var connectedIDs: Set<String>
    private var outIDs: Set<String> = []
    // Players who pressed the button on the current screen
    private var readyIDs: Set<String> = []

    // What happens tonight
    private var gangVote: GangVote?
    private var gangIsDone = false
    private var gangTargetID: String?
    private var protectedID: String?
    private var lastProtectedID: String?
    private var currentTurn: Role?
    private var turnIsDone = false

    // Players who want to vote before the discussion time is up
    private var isDiscussing = false
    private var skipIDs: Set<String> = []

    // Today's vote: voter to the player they chose
    private var candidateIDs: Set<String> = []
    private var votes: [String: String] = [:]

    init(players: [Player],
         gangChooseDuration: Int = 30,
         soloChooseDuration: Int = 45,
         send: @escaping (GameMessage, [String]) -> Void) {
        self.players = players
        self.gangChooseDuration = gangChooseDuration
        self.soloChooseDuration = soloChooseDuration
        self.send = send
        self.connectedIDs = Set(players.map(\.id))
    }

    // MARK: - اللاعبين

    private var livingIDs: Set<String> { connectedIDs.subtracting(outIDs) }

    private func livingIDs(with role: Role) -> [String] {
        assignments
            .filter { $0.role == role && livingIDs.contains($0.playerID) }
            .map(\.playerID)
    }

    /// Nil while the game goes on
    private var winner: Role? {
        let gangCount = livingIDs(with: .gang).count
        if gangCount == 0 { return .citizen }
        return gangCount >= livingIDs.count - gangCount ? .gang : nil
    }

    // Players who are out still follow the game on their phones
    private func sendToAll(_ message: GameMessage) {
        send(message, Array(connectedIDs))
    }

    // MARK: - بداية اللعبة

    /// يوزّع الأدوار (shuffled) ويرسل لكل لاعب دوره بس.
    func startGame() {
        gameTask = nil
        round = 0
        outIDs = []
        readyIDs = []
        lastProtectedID = nil
        isDiscussing = false
        isRunning = true

        assignments = RoleAssigner.assign(players.filter { connectedIDs.contains($0.id) })
        for assignment in assignments {
            send(.roleAssignment(assignment), [assignment.playerID])
        }
    }

    func stop() {
        gameTask?.cancel()
    }

    /// The first night starts once everyone understood their role
    private func startIfEveryoneIsReady() {
        guard gameTask == nil, livingIDs.isSubset(of: readyIDs) else { return }
        gameTask = Task { [weak self] in
            await self?.playGame()
        }
    }

    // MARK: - استقبال الرسايل

    func handle(_ message: GameMessage, from playerID: String) {
        // Players who are out can't choose or vote
        guard livingIDs.contains(playerID) else { return }

        switch message {
        case .roleUnderstood:
            readyIDs.insert(playerID)
            startIfEveryoneIsReady()
        case .ready:
            readyIDs.insert(playerID)
        case .gangRoundStarted:
            openGangVote(from: playerID)
        case .gangChoice(let choice):
            // نتأكد إن الرسالة جاية من صاحبها فعلاً
            guard choice.playerID == playerID else { return }
            receive(choice)
        case .guardianChoice(let targetID):
            receiveProtection(of: targetID, from: playerID)
        case .trackerChoice(let targetID):
            receiveInspection(of: targetID, from: playerID)
        case .skipDiscussion:
            guard isDiscussing else { return }
            skipIDs.insert(playerID)
            sendSkips()
        case .vote(let targetID):
            guard candidateIDs.contains(targetID), targetID != playerID else { return }
            votes[playerID] = targetID
        default:
            break // الرسايل الثانية يرسلها المضيف، ما يستقبلها
        }
    }

    /// Stops waiting for a player who left or lost connection
    func playerLeft(_ playerID: String) {
        connectedIDs.remove(playerID)

        // Ends right away if the game can't go on without them
        if isRunning, winner != nil {
            gameTask?.cancel()
            endGameIfWon()
            gameTask = Task { [weak self] in
                await self?.playAgain()
            }
            return
        }
        if isDiscussing { sendSkips() }
        startIfEveryoneIsReady()
    }

    // MARK: - اللعبة كاملة: ليل ثم نهار، لين يفوز أحد

    private func playGame() async {
        while !Task.isCancelled {
            round += 1
            guard let nightResult = await playNight() else { return }
            guard await showNightResult(nightResult) else { return }
            if endGameIfWon() { break }

            guard let voteResult = await playDay() else { return }
            guard await showVoteResult(voteResult) else { return }
            if endGameIfWon() { break }
        }
        await playAgain()
    }

    /// Waits for everyone still in the session, then starts over with new roles
    private func playAgain() async {
        outIDs = []
        readyIDs = []
        guard await wait(.infinity, until: {
            connectedIDs.count >= RoleRules.minPlayers && connectedIDs.isSubset(of: readyIDs)
        }) else { return }
        startGame()
        sendToAll(.gameRestarted)
    }

    @discardableResult
    private func endGameIfWon() -> Bool {
        guard let winner else { return false }
        isRunning = false
        isDiscussing = false

        // Everyone who played, even those who left
        let finalPlayers = assignments.compactMap { assignment in
            players.first { $0.id == assignment.playerID }
                .map { FinalPlayer(player: $0, role: assignment.role) }
        }
        sendToAll(.gameEnded(winner: winner, players: finalPlayers))
        return true
    }

    // MARK: - الليل: العصابة ثم الحارس ثم قصّاص الأثر

    /// Returns nil if the game was stopped
    private func playNight() async -> NightResult? {
        gangVote = nil
        gangIsDone = false
        gangTargetID = nil
        protectedID = nil
        sendToAll(.nightStarted(round: round))

        guard await playGangTurn() else { return nil }
        guard await runTurn(of: .guardian, narration: .guardianWake) else { return nil }
        guard await runTurn(of: .tracker, narration: .trackerWake) else { return nil }
        lastProtectedID = protectedID

        guard let gangTargetID else { return .nobodyChosen }
        return gangTargetID == protectedID ? .protected : .playerOut(playerID: gangTargetID)
    }

    private func playGangTurn() async -> Bool {
        // The night goes on even if the gang never opens its message
        let narration = Self.duration(of: round == 1 ? .nightFirst : .nightStart)
            + Self.duration(of: .gangWake)
        guard await wait(narration + 60, until: { gangVote != nil }) else { return false }

        // Until they agree, or the time is up
        if gangVote != nil {
            guard await wait(Double(gangChooseDuration), until: { gangTargetID != nil }) else { return false }
        }
        gangIsDone = true

        let result = gangTargetID.map { GangResult.agreed(targetID: $0) } ?? .timeUp
        send(.gangResult(result), livingIDs(with: .gang))

        // Time for VoiceOver to read the result, then the screen hides by itself (2 seconds)
        guard await wait(gangTargetID == nil ? 9 : 7) else { return false }
        return await endTurn(of: .gang)
    }

    /// أول واحد من العصابة يبدأ العداد
    private func openGangVote(from playerID: String) {
        let gangIDs = livingIDs(with: .gang)
        guard gangIDs.contains(playerID), gangVote == nil, !gangIsDone else { return }
        gangVote = GangVote(gangIDs: gangIDs)
    }

    private func receive(_ choice: GangChoice) {
        guard !gangIsDone, gangTargetID == nil else { return }
        gangVote?.record(choice)
        guard let gangVote else { return }
        send(.gangChoicesUpdate(GangChoicesUpdate(choices: gangVote.choices)), gangVote.gangIDs)
        gangTargetID = gangVote.agreedTargetID
    }

    /// Runs one role's turn. Returns false if the game was stopped.
    private func runTurn(of role: Role, narration: AudioKey) async -> Bool {
        // Small games don't have every role
        guard assignments.contains(where: { $0.role == role }) else { return true }

        currentTurn = role
        turnIsDone = false
        sendToAll(.turnStarted(role))

        // If the player is out, the turn looks like a real one: some time to choose,
        // then the same time to read the result, so nobody notices
        let isPlaying = !livingIDs(with: role).isEmpty
        let chooseTime = isPlaying ? Double(soloChooseDuration) + 2 : Double.random(in: 5...15)
        guard await wait(Self.duration(of: narration) + chooseTime, until: { turnIsDone }) else { return false }
        currentTurn = nil

        // The result shows, VoiceOver reads it, and it hides by itself. Then everyone sees that the role went to sleep.
        let didChoose = turnIsDone || !isPlaying
        guard await wait(didChoose ? Self.resultTime(of: role) : 1) else { return false }
        return await endTurn(of: role)
    }

    /// All phones show the same screen, so nobody knows who just played
    private func endTurn(of role: Role) async -> Bool {
        sendToAll(.turnEnded(role))
        return await showScreen(for: 4, narration: .sleep(of: role))
    }

    private func receiveProtection(of targetID: String, from playerID: String) {
        guard currentTurn == .guardian, !turnIsDone,
              livingIDs(with: .guardian).contains(playerID),
              targetID != lastProtectedID else { return }
        protectedID = targetID
        turnIsDone = true
    }

    private func receiveInspection(of targetID: String, from playerID: String) {
        guard currentTurn == .tracker, !turnIsDone,
              livingIDs(with: .tracker).contains(playerID) else { return }
        let isGang = assignments.contains { $0.playerID == targetID && $0.role == .gang }
        send(.trackerResult(isGang: isGang), [playerID])
        turnIsDone = true
    }

    // MARK: - الصباح

    private func showNightResult(_ result: NightResult) async -> Bool {
        sendToAll(.nightEnded(result))
        guard await showScreen(for: 4, narration: .morning) else { return false }

        var narration = AudioKey.noOneOut
        if case .playerOut(let playerID) = result {
            outIDs.insert(playerID)
            narration = .nightResult
        }
        sendToAll(.showNightResult)
        return await showScreen(for: 7, narration: narration)
    }

    // MARK: - النهار: النقاش ثم التصويت

    /// Returns nil if the game was stopped
    private func playDay() async -> VoteResult? {
        skipIDs = []
        isDiscussing = true
        sendToAll(.discussionStarted)
        guard await wait(Self.duration(of: .discussion) + Double(GameTimes.discussion),
                         until: { mostWantToSkip }) else { return nil }
        isDiscussing = false

        // Everyone can be chosen. A tie gets one more vote between the tied players.
        guard let top = await runVote(between: livingIDs, isRevote: false) else { return nil }
        guard top.count > 1 else { return Self.result(of: top) }
        guard let secondTop = await runVote(between: top, isRevote: true) else { return nil }
        return Self.result(of: secondTop)
    }

    /// More than half of the living players
    private var mostWantToSkip: Bool {
        livingIDs.intersection(skipIDs).count * 2 > livingIDs.count
    }

    private func sendSkips() {
        sendToAll(.discussionSkips(count: livingIDs.intersection(skipIDs).count,
                                   total: livingIDs.count))
    }

    /// Returns the players with the most votes, or nil if the game was stopped
    private func runVote(between candidates: Set<String>, isRevote: Bool) async -> Set<String>? {
        candidateIDs = candidates
        votes = [:]
        sendToAll(.votingStarted(candidateIDs: Array(candidates), isRevote: isRevote))

        // Two more seconds for votes sent at the last moment
        let narration = Self.duration(of: isRevote ? .voteAgain : .voting)
        guard await wait(narration + Double(GameTimes.vote) + 2,
                         until: { livingIDs.isSubset(of: votes.keys) }) else { return nil }
        candidateIDs = []

        // A short pause, then the result
        sendToAll(.votingEnded)
        guard await wait(2) else { return nil }

        // Votes for a player who left don't count
        let counts = Dictionary(grouping: votes.values.filter { livingIDs.contains($0) }) { $0 }
            .mapValues(\.count)
        let most = counts.values.max()
        return Set(counts.filter { $0.value == most }.keys)
    }

    private static func result(of top: Set<String>) -> VoteResult {
        if top.count > 1 { return .tie }
        guard let playerID = top.first else { return .nobodyVoted }
        return .playerOut(playerID: playerID)
    }

    private func showVoteResult(_ result: VoteResult) async -> Bool {
        let narration: AudioKey
        switch result {
        case .playerOut(let playerID):
            outIDs.insert(playerID)
            narration = .votedOut
        case .tie:
            narration = .tie
        case .nobodyVoted:
            narration = .noVotes
        }
        sendToAll(.voteEnded(result))
        return await showScreen(for: 7, narration: narration)
    }

    // MARK: - الوقت

    /// How long a role's result stays on its phone before it hides by itself:
    /// the result's sound, VoiceOver reading it, and 2 seconds
    private static func resultTime(of role: Role) -> Double {
        switch role {
        case .tracker:
            return max(duration(of: .trackerRight), duration(of: .trackerWrong)) + 7
        default:
            return 7
        }
    }

    private static func duration(of key: AudioKey) -> Double {
        NarratorPlayer.shared.duration(of: key)
    }

    /// Keeps a screen long enough to read it, or until Fahd finishes if he takes longer
    private func showScreen(for seconds: Double, narration: AudioKey) async -> Bool {
        await wait(max(seconds, Self.duration(of: narration) + 1))
    }

    /// Waits until the time is up or the condition is met. Returns false if the game was stopped.
    private func wait(_ seconds: Double, until isDone: () -> Bool = { false }) async -> Bool {
        var secondsLeft = seconds
        while secondsLeft > 0 && !isDone() {
            guard (try? await Task.sleep(for: .seconds(0.5))) != nil else { return false }
            secondsLeft -= 0.5
        }
        return !Task.isCancelled
    }
}

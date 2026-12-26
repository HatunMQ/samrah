//
//  GameHostEngine.swift
//  Samrah
//
//  عقل المضيف: يشتغل على جوال اللي سوّى الجلسة بس.
//  يوزّع الأدوار، ويحسب اتفاق العصابة، ويشغّل العداد، ويرسل النتايج.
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

    private(set) var assignments: [RoleAssignment] = []
    private var vote = GangVote(gangIDs: [])
    private var gangRoundRunning = false
    private var gangRoundFinished = false
    private var timerTask: Task<Void, Never>?
    private var nightTask: Task<Void, Never>?

    // Players still in the game, and who understood their role
    private var activeIDs: Set<String>
    private var readyIDs: Set<String> = []
    private var nightHasStarted = false

    // What happened tonight
    private var gangTargetID: String?
    private var protectedID: String?
    private var lastProtectedID: String?
    private var currentTurn: Role?
    private var turnIsDone = false

    init(players: [Player],
         gangChooseDuration: Int = 30,
         soloChooseDuration: Int = 45,
         send: @escaping (GameMessage, [String]) -> Void) {
        self.players = players
        self.gangChooseDuration = gangChooseDuration
        self.soloChooseDuration = soloChooseDuration
        self.send = send
        self.activeIDs = Set(players.map(\.id))
    }

    /// Players with this role who are still in the game
    private func activeIDs(with role: Role) -> [String] {
        assignments
            .filter { $0.role == role && activeIDs.contains($0.playerID) }
            .map(\.playerID)
    }

    var gangIDs: [String] { activeIDs(with: .gang) }

    private func sendToAll(_ message: GameMessage) {
        send(message, Array(activeIDs))
    }

    // MARK: - بداية اللعبة

    /// يوزّع الأدوار (shuffled) ويرسل لكل لاعب دوره بس.
    func startGame() {
        assignments = RoleAssigner.assign(players)
        for assignment in assignments {
            send(.roleAssignment(assignment), [assignment.playerID])
        }
    }

    func stop() {
        timerTask?.cancel()
        nightTask?.cancel()
    }

    // MARK: - استقبال الرسايل

    func handle(_ message: GameMessage, from playerID: String) {
        switch message {
        case .roleUnderstood:
            readyIDs.insert(playerID)
            startNightIfEveryoneIsReady()
        case .gangRoundStarted:
            // Only a gang member can start the round
            guard gangIDs.contains(playerID) else { return }
            startGangRoundIfNeeded()
        case .gangChoice(let choice):
            // نتأكد إن الرسالة جاية من صاحبها فعلاً
            guard choice.playerID == playerID else { return }
            receive(choice)
        case .guardianChoice(let targetID):
            receiveProtection(of: targetID, from: playerID)
        case .trackerChoice(let targetID):
            receiveInspection(of: targetID, from: playerID)
        default:
            break // الرسايل الثانية يرسلها المضيف، ما يستقبلها
        }
    }

    /// Stops waiting for a player who left or lost connection
    func playerLeft(_ playerID: String) {
        activeIDs.remove(playerID)
        startNightIfEveryoneIsReady()
    }

    // MARK: - بداية الليل

    /// All phones start the night together, once everyone understood their role
    private func startNightIfEveryoneIsReady() {
        guard !nightHasStarted, activeIDs.isSubset(of: readyIDs) else { return }
        nightHasStarted = true
        sendToAll(.nightStarted)

        // The night goes on even if the gang never opens its message
        timerTask = Task { [weak self] in
            let narration = Self.duration(of: .nightFirst) + Self.duration(of: .gangWake)
            guard await Self.pause(narration + 60) else { return }
            self?.finishGangRound(.timeUp)
        }
    }

    // MARK: - اتفاق العصابة

    private func startGangRoundIfNeeded() {
        guard !gangRoundRunning, !gangRoundFinished else { return } // أول واحد من العصابة يبدأ العداد
        gangRoundRunning = true
        vote = GangVote(gangIDs: gangIDs)

        timerTask?.cancel()
        let seconds = Double(gangChooseDuration)
        timerTask = Task { [weak self] in
            guard await Self.pause(seconds) else { return }
            self?.finishGangRound(.timeUp)
        }
    }

    private func receive(_ choice: GangChoice) {
        guard gangRoundRunning else { return }
        vote.record(choice)
        send(.gangChoicesUpdate(GangChoicesUpdate(choices: vote.choices)), gangIDs)
        if let agreed = vote.agreedTargetID {
            finishGangRound(.agreed(targetID: agreed))
        }
    }

    private func finishGangRound(_ result: GangResult) {
        guard !gangRoundFinished else { return }
        gangRoundFinished = true
        gangRoundRunning = false
        timerTask?.cancel()

        if case .agreed(let targetID) = result {
            gangTargetID = targetID
        }
        send(.gangResult(result), gangIDs)

        nightTask = Task { [weak self] in
            await self?.finishNight()
        }
    }

    // MARK: - بقية الليل: الحارس ثم قصّاص الأثر

    private func finishNight() async {
        // Time for the gang to read its result
        guard await Self.pause(5) else { return }
        sendToAll(.gangSleep)
        guard await Self.pause(Self.duration(of: .gangSleep) + 1) else { return }

        guard await runTurn(of: .guardian, narration: .guardianWake) else { return }
        guard await runTurn(of: .tracker, narration: .trackerWake) else { return }

        lastProtectedID = protectedID
        let victimID = gangTargetID == protectedID ? nil : gangTargetID
        sendToAll(.nightEnded(victimID: victimID))
    }

    /// Runs one role's turn. Returns false if the game was stopped.
    private func runTurn(of role: Role, narration: AudioKey) async -> Bool {
        // Small games don't have every role
        guard assignments.contains(where: { $0.role == role }) else { return true }

        currentTurn = role
        turnIsDone = false
        sendToAll(.turnStarted(role))

        // If the player left, the turn still takes a while, so nobody notices
        let isPlaying = !activeIDs(with: role).isEmpty
        let chooseTime = isPlaying ? Double(soloChooseDuration) + 2 : Double.random(in: 10...20)
        var secondsLeft = Self.duration(of: narration) + chooseTime

        while secondsLeft > 0 && !turnIsDone {
            guard await Self.pause(0.5) else { return false }
            secondsLeft -= 0.5
        }
        currentTurn = nil

        // Time to read the result before the next turn
        return await Self.pause(turnIsDone ? 8 : 1)
    }

    private func receiveProtection(of targetID: String, from playerID: String) {
        guard currentTurn == .guardian, !turnIsDone,
              activeIDs(with: .guardian).contains(playerID),
              targetID != lastProtectedID else { return }
        protectedID = targetID
        turnIsDone = true
    }

    private func receiveInspection(of targetID: String, from playerID: String) {
        guard currentTurn == .tracker, !turnIsDone,
              activeIDs(with: .tracker).contains(playerID) else { return }
        let isGang = assignments.contains { $0.playerID == targetID && $0.role == .gang }
        send(.trackerResult(isGang: isGang), [playerID])
        turnIsDone = true
    }

    // MARK: - الوقت

    private static func duration(of key: AudioKey) -> Double {
        NarratorPlayer.shared.duration(of: key)
    }

    /// Waits, and returns false if the game was stopped meanwhile
    private static func pause(_ seconds: Double) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}

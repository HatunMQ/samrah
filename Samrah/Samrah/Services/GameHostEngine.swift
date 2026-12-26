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

    /// يرسل رسالة لمجموعة لاعبين (بأرقامهم)
    private let send: (GameMessage, [String]) -> Void

    private(set) var assignments: [RoleAssignment] = []
    private var vote = GangVote(gangIDs: [])
    private var gangRoundRunning = false
    private var timerTask: Task<Void, Never>?

    // Players still in the game, and who understood their role
    private var activeIDs: Set<String>
    private var readyIDs: Set<String> = []
    private var nightHasStarted = false

    init(players: [Player],
         gangChooseDuration: Int = 30,
         send: @escaping (GameMessage, [String]) -> Void) {
        self.players = players
        self.gangChooseDuration = gangChooseDuration
        self.send = send
        self.activeIDs = Set(players.map(\.id))
    }

    /// Gang members who are still in the game
    var gangIDs: [String] {
        assignments
            .filter { $0.role == .gang && activeIDs.contains($0.playerID) }
            .map(\.playerID)
    }

    // MARK: - بداية اللعبة

    /// يوزّع الأدوار (shuffled) ويرسل لكل لاعب دوره بس.
    func startGame() {
        assignments = RoleAssigner.assign(players)
        for assignment in assignments {
            send(.roleAssignment(assignment), [assignment.playerID])
        }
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
        send(.nightStarted, Array(activeIDs))
    }

    // MARK: - اتفاق العصابة

    private func startGangRoundIfNeeded() {
        guard !gangRoundRunning else { return } // أول واحد من العصابة يبدأ العداد
        gangRoundRunning = true
        vote = GangVote(gangIDs: gangIDs)

        timerTask?.cancel()
        let duration = Double(gangChooseDuration)
        timerTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            if Task.isCancelled { return }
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
        guard gangRoundRunning else { return }
        gangRoundRunning = false
        timerTask?.cancel()
        send(.gangResult(result), gangIDs)
    }

    /// النتيجة اللي اتفقت عليها العصابة (للمراحل الجاية: الصبح ومين طلع)
    var lastGangTarget: String? { vote.agreedTargetID }
}

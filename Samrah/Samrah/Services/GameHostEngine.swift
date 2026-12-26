//
//  GameHostEngine.swift
//  Samrah
//
//  عقل المضيف: يشتغل على جوال اللي سوّى الجلسة بس.
//  يوزّع الأدوار، ويحسب اتفاق العصابة، ويشغّل العداد، ويرسل النتايج.
//  المضيف نفسه يلعب عادي ولا يشوف أدوار غيره (الشاشات ما تعرض إلا دوره).
//
//  👩‍💻 للمياء، طريقة الربط:
//  1) بعد "ابدأ اللعبة" في "اكتملت اللمّة":
//       let host = GameHostEngine(players: playersInLobby) { message, toPlayerIDs in
//           // أرسلي message.encoded() لكل لاعب في toPlayerIDs
//           // (لو المضيف نفسه منهم، وصّليها لجلسته محلياً بدون شبكة)
//       }
//       host.startGame()
//  2) كل ما توصل المضيف رسالة من لاعب:
//       host.handle(message, from: playerID)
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

    init(players: [Player],
         gangChooseDuration: Int = 30,
         send: @escaping (GameMessage, [String]) -> Void) {
        self.players = players
        self.gangChooseDuration = gangChooseDuration
        self.send = send
    }

    var gangIDs: [String] {
        assignments.filter { $0.role == .gang }.map(\.playerID)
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
        case .gangRoundStarted:
            startGangRoundIfNeeded()
        case .gangChoice(let choice):
            // نتأكد إن الرسالة جاية من صاحبها فعلاً
            guard choice.playerID == playerID else { return }
            receive(choice)
        default:
            break // الرسايل الثانية يرسلها المضيف، ما يستقبلها
        }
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

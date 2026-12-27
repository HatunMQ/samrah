//
//  GameMessages.swift
//  Samrah
//
//  الرسايل اللي تنرسل بين الجوالات. كلها Codable.
//  المضيف (صاحب الجلسة) هو اللي يحسب ويرسل النتايج.
//

import Foundation

/// المضيف ← كل لاعب: دورك (كل جوال يوصله دوره بس)
nonisolated struct RoleAssignment: Codable, Equatable {
    let playerID: String
    let role: Role
    /// ربعك في العصابة (فاضية لو مو من العصابة)
    let gangPartners: [Player]
}

/// لاعب من العصابة ← المضيف: اخترت فلان
nonisolated struct GangChoice: Codable, Equatable {
    let playerID: String
    let targetID: String?
}

/// المضيف ← العصابة: اختيارات الكل الحين (رقم اللاعب ← رقم اللي اختاره)
nonisolated struct GangChoicesUpdate: Codable, Equatable {
    let choices: [String: String]
}

/// المضيف ← العصابة: نتيجة الاتفاق
nonisolated enum GangResult: Codable, Equatable {
    case agreed(targetID: String)
    case timeUp
}

// MARK: - النهار

/// How long the discussion and the vote take, in seconds
nonisolated enum GameTimes {
    static let discussion = 120
    static let vote = 20
}

/// One player and their role, shown when the game ends
nonisolated struct FinalPlayer: Codable, Equatable {
    let player: Player
    let role: Role
}

/// How the night ended
nonisolated enum NightResult: Codable, Equatable {
    case playerOut(playerID: String)
    // The guardian protected the gang's target
    case protected
    // The gang didn't agree on anyone
    case nobodyChosen
}

/// How the vote ended
nonisolated enum VoteResult: Codable, Equatable {
    case playerOut(playerID: String)
    // Tied for the second time
    case tie
    case nobodyVoted
}

// MARK: - الظرف اللي ينرسل بالشبكة

/// كل رسالة بين الجوالات تنرسل داخل GameMessage.
nonisolated enum GameMessage: Codable, Equatable {
    // المضيف ← لاعب واحد
    case roleAssignment(RoleAssignment)

    // Player to host: I understood my role
    case roleUnderstood
    // Player to host: I pressed the button, waiting for the others
    case ready
    // Host to everyone: the night starts
    case nightStarted(round: Int)

    // العصابة ← المضيف
    case gangRoundStarted(playerID: String)
    case gangChoice(GangChoice)
    // المضيف ← العصابة
    case gangChoicesUpdate(GangChoicesUpdate)
    case gangResult(GangResult)

    // Host to everyone: the gang goes back to sleep
    case gangSleep
    // Host to everyone: it is this role's turn
    case turnStarted(Role)

    // Guardian to host, and tracker to host
    case guardianChoice(targetID: String)
    case trackerChoice(targetID: String)
    // Host to the tracker only
    case trackerResult(isGang: Bool)

    // Host to everyone: the morning came, then what happened at night
    case nightEnded(NightResult)
    case showNightResult

    // Host to everyone: the discussion, then the vote
    case discussionStarted
    // Player to host: I'm ready to vote before the time is up
    case skipDiscussion
    // Host to everyone: how many players want to skip
    case discussionSkips(count: Int, total: Int)
    case votingStarted(candidateIDs: [String], isRevote: Bool)
    // Player to host
    case vote(targetID: String)
    // Host to everyone: no more votes, then the result
    case votingEnded
    case voteEnded(VoteResult)

    // Host to everyone: who won, and every player's role, even those who left
    case gameEnded(winner: Role, players: [FinalPlayer])
    // Host to everyone: same players, new roles
    case gameRestarted
}

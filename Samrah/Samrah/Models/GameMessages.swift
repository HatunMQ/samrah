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

// MARK: - الظرف اللي ينرسل بالشبكة

/// كل رسالة بين الجوالات تنرسل داخل GameMessage.
nonisolated enum GameMessage: Codable, Equatable {
    // المضيف ← لاعب واحد
    case roleAssignment(RoleAssignment)

    // Player to host: I understood my role
    case roleUnderstood
    // Host to everyone: all players are ready, start the night
    case nightStarted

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

    // Host to everyone: who was attacked. Nil if nobody was, or they were protected.
    case nightEnded(victimID: String?)
}

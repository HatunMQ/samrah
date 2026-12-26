//
//  GameMessages.swift
//  Samrah
//
//  الرسايل اللي تنرسل بين الجوالات. كلها Codable.
//  المضيف (صاحب الجلسة) هو اللي يحسب ويرسل النتايج.
//

import Foundation

/// المضيف ← كل لاعب: دورك (كل جوال يوصله دوره بس)
struct RoleAssignment: Codable, Equatable {
    let playerID: String
    let role: Role
    /// ربعك في العصابة (فاضية لو مو من العصابة)
    let gangPartners: [Player]
}

/// لاعب من العصابة ← المضيف: اخترت فلان
struct GangChoice: Codable, Equatable {
    let playerID: String
    let targetID: String?
}

/// المضيف ← العصابة: اختيارات الكل الحين (رقم اللاعب ← رقم اللي اختاره)
struct GangChoicesUpdate: Codable, Equatable {
    let choices: [String: String]
}

/// المضيف ← العصابة: نتيجة الاتفاق
enum GangResult: Codable, Equatable {
    case agreed(targetID: String)
    case timeUp
}

// MARK: - الظرف اللي ينرسل بالشبكة

/// 👩‍💻 للمياء: كل رسالة بين الجوالات تنرسل داخل GameMessage.
/// للإرسال: let data = try message.encoded()
/// للاستقبال: let message = try GameMessage.decoded(from: data)
enum GameMessage: Codable, Equatable {
    // المضيف ← لاعب واحد
    case roleAssignment(RoleAssignment)
    // العصابة ← المضيف
    case gangRoundStarted(playerID: String)
    case gangChoice(GangChoice)
    // المضيف ← العصابة
    case gangChoicesUpdate(GangChoicesUpdate)
    case gangResult(GangResult)

    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    static func decoded(from data: Data) throws -> GameMessage {
        try JSONDecoder().decode(GameMessage.self, from: data)
    }
}

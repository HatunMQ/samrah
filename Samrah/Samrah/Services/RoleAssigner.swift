//
//  RoleAssigner.swift
//  Samrah
//
//  توزيع الأدوار. يشتغل على جوال المضيف بس.
//

import Foundation

enum RoleRules {
    /// أقل عدد لاعبين (لو ٣ ممكن تخلص اللعبة من أول ليلة)
    static let minPlayers = 4

    /// ⚙️ كل قواعد التوزيع هنا، غيروها لو اتفقتوا على شي ثاني.
    /// العصابة: ثلث اللاعبين بدون كسور (٤ = ١، ٦ = ٢، ٩ = ٣) — اقتراح لمياء
    static func gangCount(players: Int) -> Int { max(1, players / 3) }

//    // The guardian joins from 6 players
//    static func hasGuardian(players: Int) -> Bool { players >= 6 }
//
//    // The tracker joins from 7 players
//    static func hasTracker(players: Int) -> Bool { players >= 7 }
    static func hasGuardian(players: Int) -> Bool { players >= 4 }
    static func hasTracker(players: Int) -> Bool { players >= 4 }
}

enum RoleAssigner {

    /// يجهز أدوار بعدد اللاعبين، يخلطها، ويعطي كل لاعب واحد.
    /// يرجّع لكل لاعب: دوره وربعه في العصابة.
    static func assign(_ players: [Player]) -> [RoleAssignment] {
        let count = players.count
        var roles: [Role] = Array(repeating: .gang, count: RoleRules.gangCount(players: count))
        if RoleRules.hasGuardian(players: count) { roles.append(.guardian) }
        if RoleRules.hasTracker(players: count) { roles.append(.tracker) }
        roles += Array(repeating: .citizen, count: max(0, count - roles.count))

        let shuffledRoles = roles.shuffled()
        let pairs = zip(players, shuffledRoles).map { ($0, $1) }
        let gang = pairs.filter { $0.1 == .gang }.map { $0.0 }

        return pairs.map { player, role in
            RoleAssignment(
                playerID: player.id,
                role: role,
                gangPartners: role == .gang ? gang.filter { $0 != player } : []
            )
        }
    }
}

/// حساب اتفاق العصابة. يشتغل على جوال المضيف بس.
struct GangVote {
    let gangIDs: [String]
    private(set) var choices: [String: String] = [:]   // لاعب ← اختياره

    init(gangIDs: [String]) {
        self.gangIDs = gangIDs
    }

    mutating func record(_ choice: GangChoice) {
        guard gangIDs.contains(choice.playerID) else { return }
        choices[choice.playerID] = choice.targetID
    }

    /// لو كل العصابة اختاروا نفس الاسم يرجّع رقمه، وإلا nil
    var agreedTargetID: String? {
        let picked = gangIDs.compactMap { choices[$0] }
        guard picked.count == gangIDs.count, let first = picked.first else { return nil }
        return picked.allSatisfy { $0 == first } ? first : nil
    }
}

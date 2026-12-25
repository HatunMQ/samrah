//
//  GameStore.swift
//  Samrah
//
//  Created by Lamya Alzahrani on 14/07/1448 AH.
//
import Foundation
import Observation

@Observable
final class GameStore {
    var players: [Player] = []

    var alivePlayers: [Player] {
        players.filter { $0.isAlive }
    }

    func addPlayer(name: String, role: Role = .citizen) {
        players.append(Player(name: name, role: role))
    }

    func eliminate(_ id: UUID) {
        guard let index = players.firstIndex(where: { $0.id == id }) else { return }
        players[index].isAlive = false
    }

    // nil يعني اللعبة مستمرة
    var winner: Role? {
        let mafia = alivePlayers.filter { $0.role == .mafia }.count
        if mafia == 0 { return .citizen }
        if mafia >= alivePlayers.count - mafia { return .mafia }
        return nil
    }
}

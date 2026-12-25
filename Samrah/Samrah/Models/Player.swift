//
//  Player.swift
//  Samrah
//
//  Created by Lamya Alzahrani on 14/07/1448 AH.
//
import Foundation

enum Role: String, Codable {
    case citizen   // أهل الحارة
    case mafia     // العصابة
}

struct Player: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var role: Role = .citizen
    var isAlive = true
}

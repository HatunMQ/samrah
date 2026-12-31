//
//  Player.swift
//  Samrah
//
//  كل شي هنا Codable عشان لمياء تقدر ترسله بالشبكة بين الجوالات.
//

import Foundation

/// لاعب في الجلسة
nonisolated struct Player: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let name: String
    var avatar = "avatar1"
}

/// أدوار اللعبة (نفس الأسماء عند لمياء)
nonisolated enum Role: String, Codable, CaseIterable {
    case gang      // عصابة الحارة
    case guardian  // حارس الحارة
    case tracker   // قصّاص الأثر
    case citizen   // أهل الحارة
}

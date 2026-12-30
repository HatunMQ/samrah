//
//  SamrahTheme.swift
//  Samrah
//
//  ألوان وخطوط التصميم في مكان واحد.
//

import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255
        )
    }
}

enum SamrahTheme {
    static let background   = Color(hex: 0x13112A)   // خلفية الشاشة
    static let panel        = Color(hex: 0x24213F)   // الكرت
    static let tile         = Color(hex: 0x2F2B52)   // خانة اسم لاعب
    static let goldTop      = Color(hex: 0xF4D883)
    static let goldBottom   = Color(hex: 0xDDB15A)
    static let onGold       = Color(hex: 0x2A2140)   // نص فوق الزر الذهبي
    static let secondary    = Color(hex: 0x4A4574)
    static let secondaryBorder = Color(hex: 0x6E68A3)
    static let textPrimary  = Color.white
    static let textSecondary = Color.white.opacity(0.75)

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [goldTop, goldBottom], startPoint: .top, endPoint: .bottom)
    }
}

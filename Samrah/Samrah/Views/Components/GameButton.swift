//
//  GameButton.swift
//  Samrah
//
//  الأزرار: ذهبي (أساسي) وبنفسجي (ثانوي).
//  الشكل نفسه موجود في SamrahButtonStyle.swift
//

import SwiftUI

struct GameButton: View {
    enum Style { case primary, secondary }

    let title: String
    var style: Style = .primary
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(style == .primary ? SamrahButtonStyle.gold : SamrahButtonStyle.purple)
            .disabled(!isEnabled)
    }
}

#Preview {
    VStack(spacing: 12) {
        GameButton(title: "ندخل الحارة") {}
        GameButton(title: "اختبر الصوت أول", style: .secondary) {}
        GameButton(title: "زر مقفل", isEnabled: false) {}
    }
    .padding(.horizontal, 26)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
}

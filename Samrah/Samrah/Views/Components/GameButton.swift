//
//  GameButton.swift
//  Samrah
//
//  الأزرار: ذهبي (أساسي) وبنفسجي (ثانوي).
//

import SwiftUI

struct GameButton: View {
    enum Style { case primary, secondary }

    let title: String
    var style: Style = .primary
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .foregroundStyle(style == .primary ? SamrahTheme.onGold : SamrahTheme.textPrimary)
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(style == .secondary ? SamrahTheme.secondaryBorder : .clear, lineWidth: 1)
                )
                .opacity(isEnabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var background: some View {
        switch style {
        case .primary:   SamrahTheme.goldGradient
        case .secondary: SamrahTheme.secondary
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        GameButton(title: "ندخل الحارة") {}
        GameButton(title: "اختبر الصوت أول", style: .secondary) {}
    }
    .padding()
    .background(SamrahTheme.background)
}

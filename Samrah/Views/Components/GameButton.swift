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
    /// وش يصير لو ضغطه (لـ VoiceOver). لو فاضي ياخذه من SamrahHints.
    var hint: String? = nil
    /// ليش الزر مقفل (لـ VoiceOver)
    var disabledHint: String? = nil
    let action: () -> Void

    private var voiceOverHint: String {
        if !isEnabled, let disabledHint { return disabledHint }
        return hint ?? SamrahHints.forTitle(title) ?? ""
    }

    var body: some View {
        Button(title, action: action)
            .buttonStyle(style == .primary ? SamrahButtonStyle.gold : SamrahButtonStyle.purple)
            .disabled(!isEnabled)
            .accessibilityHint(voiceOverHint)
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

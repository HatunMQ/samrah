//
//  Haptics.swift
//  Samrah
//
//  الاهتزاز: كل حدث له اهتزاز مختلف عشان الكفيف يعرفه بدون شاشة.
//

import UIKit

enum Haptics {
    // The player can turn vibration off in the settings
    private static var isEnabled: Bool { SettingsStore().isOn(.vibration) }

    /// وصلتك رسالة خاصة / دورك
    static func privateMessage() {
        guard isEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }

    /// اختيار لاعب
    static func selection() {
        guard isEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// اتفقتوا / نجاح
    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// انتهى الوقت
    static func failure() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

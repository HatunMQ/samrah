//
//  Haptics.swift
//  Samrah
//
//  الاهتزاز: كل حدث له اهتزاز مختلف عشان الكفيف يعرفه بدون شاشة.
//

import UIKit

enum Haptics {
    /// وصلتك رسالة خاصة / دورك
    static func privateMessage() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }

    /// اختيار لاعب
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// اتفقتوا / نجاح
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// انتهى الوقت
    static func failure() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

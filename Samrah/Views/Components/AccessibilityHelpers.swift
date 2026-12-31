//
//  AccessibilityHelpers.swift
//  Samrah
//
//  مساعدات VoiceOver:
//  - voiceOverStartsHere(): أول ما تفتح الشاشة، VoiceOver يروح على العنوان
//  - SamrahHints: شرح كل زر (وش يصير لو ضغطته)
//

import SwiftUI
import UIKit

// MARK: - VoiceOver يبدأ من العنوان

private struct VoiceOverStartsHere: ViewModifier {
    @AccessibilityFocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($isFocused)
            .task {
                // ننتظر شوي لين تستقر الشاشة الجديدة
                try? await Task.sleep(for: .milliseconds(500))
                if await waitForFahd() {
                    isFocused = true
                }
            }
    }

    /// Fahd and VoiceOver don't speak together on the same phone, so VoiceOver waits.
    /// Returns false if the screen closed, or the player moved to something else meanwhile.
    private func waitForFahd() async -> Bool {
        guard UIAccessibility.isVoiceOverRunning, NarratorPlayer.shared.isPlaying else { return true }

        let elementBefore = voiceOverElement
        while NarratorPlayer.shared.isPlaying {
            try? await Task.sleep(for: .milliseconds(200))
            if Task.isCancelled { return false }
        }
        return voiceOverElement === elementBefore
    }

    // What VoiceOver is on now
    private var voiceOverElement: AnyObject? {
        UIAccessibility.focusedElement(using: .notificationVoiceOver) as AnyObject?
    }
}

extension View {
    /// أول ما تفتح الشاشة، VoiceOver يبدأ يقرأ من هنا (حطوها على عنوان الشاشة)
    func voiceOverStartsHere() -> some View {
        modifier(VoiceOverStartsHere())
    }
}

// MARK: - شرح الأزرار

/// وش يصير لو ضغط الزر. VoiceOver يقوله بعد اسم الزر.
/// لو زر جديد، أضيفوا شرحه هنا.
enum SamrahHints {
    static let byTitle: [String: String] = [
        // اللعبة
        "جاهز، اسمع الرسالة": "ارفع جوالك لأذنك أو البس سماعتك، بيوصلك صوت خاص فيك",
        "فهمت دوري": "تعلن إنك جاهز، وتنتظر باقي اللاعبين",
        "تأكيد الاختيار": "يرسل اختيارك لربعك في العصابة",
        "غيّر اختيارك": "يرجعك لقائمة اللاعبين عشان تختار شخص ثاني",
        "تأكيد الحماية": "يحمي اللاعب اللي اخترته الليلة",
        "تأكيد الفحص": "يفحص اللاعب، والنتيجة توصلك بصوت خاص",
        "تأكيد التصويت": "يرسل صوتك، وما تقدر تغيّره بعدها",
        "تجاوز النقاش": "تطلب نبدأ التصويت قبل ما يخلص وقت النقاش",
        "نلعب مرّة ثانية": "تبدأ لعبة جديدة مع نفس اللاعبين",
        "الرئيسية": "يطلعك للصفحة الرئيسية",
        "إيقاف صوت فهد": "يوقف صوت الراوي من جوالك",
        "إعادة صوت فهد": "يعيد آخر شي قاله الراوي من جوالك",
        "كمّل": "تكمل اللعبة باللاعبين الموجودين",
        "غادر الجلسة": "تطلع من اللعبة، وما تقدر ترجع لنفس الجولة",
        "ننتظر الباقين...": "ضغطت، وننتظر باقي اللاعبين يضغطون",
    ]

    static func forTitle(_ title: String) -> String? {
        byTitle[title]
    }

    /// للزر اللي يكون مقفل لين يختار لاعب
    static let pickPlayerFirst = "مقفل، اختر لاعب من القائمة أول"
}

//
//  PrivateMessageView.swift
//  Samrah
//
//  "عندك رسالة خاصة": قبل ما يسمع اللاعب دوره أو رسالة العصابة.
//  الجوال يهز، واللاعب يرفعه لأذنه أو يلبس سماعته.
//

import SwiftUI

struct PrivateMessageView: View {
    @Environment(GameStore.self) private var store
    var round: Int? = nil
    let lines: [String]
    let onReady: () -> Void
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "private_phone",
            fallbackSymbol: "iphone.radiowaves.left.and.right",
            round: round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: "عندك رسالة خاصة")
            Spacer().frame(height: 24)
            ForEach(lines, id: \.self) { ScreenBody(text: $0) }
        } buttons: {
            GameButton(title: "جاهز، اسمع الرسالة", action: onReady)
            GameButton(title: "اختبر الصوت أول", style: .secondary) { store.testSound() }
        }
    }
}

extension PrivateMessageView {
    /// قبل كشف الدور
    static let roleLines = [
        "وصل دورك، ارفع جوالك لأذنك أو استخدم سماعاتك",
        "تأكد إن صوت الراوي وقارئ الشاشة يوصلك لحالك"
    ]
    /// قبل رسالة العصابة
    static let gangLines = [
        "ارفع جوالك لأذنك أو استخدم سماعاتك",
        "تأكد إن صوت الراوي وقارئ الشاشة يوصلك لحالك قبل ما تسمع الرسالة"
    ]
}

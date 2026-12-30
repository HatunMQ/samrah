import SwiftUI

// Asks before leaving. The text depends on who is leaving.
struct LeaveSessionDialog: View {
    let isHost: Bool
    let playersCount: Int
    let onStay: () -> Void
    let onLeave: () -> Void

    private var isAlone: Bool { isHost && playersCount <= 1 }

    private var title: String {
        if isAlone { return "بتقفل الجلسة؟" }
        return isHost ? "بتغادر الجلسة؟" : "بتطلع من الجلسة؟"
    }

    private var message: String {
        if isAlone { return "أنت لحالك. إذا طلعت ينتهي الكود." }
        return isHost
            ? "أنت صاحب الجلسة. إذا طلعت تنتهي الجلسة على الكل."
            : "إذا طلعت ما تقدر ترجع لنفس الجولة"
    }

    var body: some View {
        SamrahDialog(title: title, message: message) {
            Button(isAlone ? "رجوع" : "ارجع للجلسة", action: onStay)
                .buttonStyle(.gold)
                .accessibilityHint("تبقى في الجلسة")
            Button(isAlone ? "إقفال الجلسة" : "تأكيد المغادرة", action: onLeave)
                .buttonStyle(.purple)
                .accessibilityHint(isHost
                                   ? "تقفل الجلسة على الكل"
                                   : "تطلع من الجلسة، وما تقدر ترجع لنفس الجولة")
        }
    }
}

#Preview("Player") {
    LeaveSessionDialog(isHost: false, playersCount: 5, onStay: { }, onLeave: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Host") {
    LeaveSessionDialog(isHost: true, playersCount: 5, onStay: { }, onLeave: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Host Alone") {
    LeaveSessionDialog(isHost: true, playersCount: 1, onStay: { }, onLeave: { })
        .environment(\.layoutDirection, .rightToLeft)
}

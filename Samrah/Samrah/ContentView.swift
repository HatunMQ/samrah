//
//  ContentView.swift
//  Samrah
//
//  بداية التطبيق (يربطها الفريق: السبلاش ← هلا والله ← وش نناديك؟ ← الرئيسية ← الجلسة).
//  شاشات اللعبة تنفتح بعد "ابدأ اللعبة" في "اكتملت اللمّة":
//      GameFlowView(session: networkSession)
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        // Temporary: opens the lobby directly for testing
        LobbyFlowView(onHome: { }, onStartGame: { })
            .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    ContentView()
}

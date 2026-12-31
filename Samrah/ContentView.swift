//
//  ContentView.swift
//  Samrah
//
//  بداية التطبيق: هلا والله ← وش نناديك؟ ← الرئيسية ← الجلسة ← اللعبة.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        AppFlowView()
            // The whole app reads from right to left
            .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    ContentView()
}

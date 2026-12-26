//
//  ContentView.swift
//  Samrah
//
//  Created by Lamya Alzahrani on 14/07/1448 AH.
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

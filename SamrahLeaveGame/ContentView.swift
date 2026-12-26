import SwiftUI

// Standalone entry. The game presents LeaveGameView with its own callbacks.
struct ContentView: View {
    @State private var showing = true
    @State private var returnedHome = false

    var body: some View {
        if showing {
            LeaveGameView(context: .player, service: DemoLeaveService()) {
                returnedHome = false
                showing = false
            } onReturnHome: {
                returnedHome = true
                showing = false
            }
        } else {
            ZStack {
                LeaveGameTheme.night.ignoresSafeArea()
                Button(returnedHome ? "إعادة التجربة" : "مغادرة") {
                    showing = true
                }
                .frame(width: 175)
                .buttonStyle(LeaveGameButtonStyle())
            }
        }
    }
}

#Preview { ContentView() }

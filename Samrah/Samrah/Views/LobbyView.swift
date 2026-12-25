import SwiftUI
import UIKit

// Waiting room where players gather before the game starts
struct LobbyView: View {
    let onLeave: () -> Void
    let onStartGame: () -> Void

    @State private var viewModel: LobbyViewModel
    @State private var showCopiedAlert = false
    @Environment(\.dynamicTypeSize) private var typeSize

    init(isHost: Bool,
         onLeave: @escaping () -> Void,
         onStartGame: @escaping () -> Void) {
        self.onLeave = onLeave
        self.onStartGame = onStartGame
        _viewModel = State(initialValue: LobbyViewModel(isHost: isHost))
    }

    var body: some View {
        PanelScreen {
            header
        } content: {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 16) {
                        Text(viewModel.title)
                            .font(.samrahTitle)
                            .accessibilityAddTraits(.isHeader)

                        if let message = viewModel.message {
                            Text(message)
                                .font(.samrahBody)
                                .foregroundStyle(Color.samrahSecondaryText)
                        }

                        if viewModel.isHost {
                            codeSection
                        }

                        PlayersGrid(players: viewModel.players)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                if viewModel.isHost {
                    hostButtons
                }
            }
        }
        .fullScreenCover(isPresented: $showCopiedAlert) {
            SamrahDialog(title: "تم نسخ الكود",
                         message: "أرسل الكود لربعك عشان يدخلون") {
                Button("رجوع للجلسة") {
                    showCopiedAlert = false
                }
                .buttonStyle(.gold)
            }
        }        .task {
            // Temporary: replace with real players from the network
            await viewModel.simulatePlayersJoining()
        }
        .onChange(of: viewModel.players.count) { oldCount, newCount in
            // VoiceOver announces each new player
            if newCount > oldCount, let player = viewModel.players.last {
                AccessibilityNotification.Announcement("دخل الجلسة: \(player.name)").post()
            }
        }
    }

    private var header: some View {
        ZStack(alignment: .topTrailing) {
            // Hidden with very large text to leave room for the button
            if !typeSize.isAccessibilitySize {
                Image(decorative: "header_people")
                    .resizable()
                    .scaledToFit()
                    // The image has empty space around the artwork
                    .frame(height: 133)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 26)
            }

            LeaveButton(action: onLeave)
                .padding(.vertical, 27)
                .padding(.trailing, 26)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var codeSection: some View {
        VStack(spacing: 4) {
            Text("كود الجلسة")
                .font(.samrahBody)
                .foregroundStyle(Color.samrahSecondaryText)
            Text(viewModel.code)
                .font(.samrahCode)
        }
        // VoiceOver reads the code digit by digit
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("كود الجلسة: " + viewModel.code.map { String($0) }.joined(separator: " "))
    }

    @ViewBuilder
    private var hostButtons: some View {
        if viewModel.canStart {
            Button("ابدأ اللعبة", action: onStartGame)
                .buttonStyle(.gold)

            Button("انسخ الكود", action: copyCode)
                .buttonStyle(.purple)
        } else {
            Button("انسخ الكود", action: copyCode)
                .buttonStyle(.gold)

            ShareLink("مشاركة الكود", item: viewModel.shareText)
                .labelStyle(.titleOnly)
                .buttonStyle(.purple)
        }
    }

    private func copyCode() {
        UIPasteboard.general.string = viewModel.code
        showCopiedAlert = true
    }
}

#Preview("المضيف") {
    LobbyView(isHost: true, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("لاعب") {
    LobbyView(isHost: false, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    LobbyView(isHost: true, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

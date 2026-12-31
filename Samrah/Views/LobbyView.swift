import SwiftUI
import UIKit

// Waiting room where players gather before the game starts
struct LobbyView: View {
    let onLeave: () -> Void
    let onStartGame: () -> Void
    
    @State private var viewModel: LobbyViewModel
    @State private var showCopiedAlert = false
    @State private var showLeaveDialog = false
    @State private var showNarratorDialog = false
    @State private var showSignInDialog = false
    @State private var isChoosingPlayer = false
    @Environment(\.dynamicTypeSize) private var typeSize
    
    init(network: SessionNetwork,
         isHost: Bool,
         onLeave: @escaping () -> Void,
         onStartGame: @escaping () -> Void) {
        self.onLeave = onLeave
        self.onStartGame = onStartGame
        _viewModel = State(initialValue: LobbyViewModel(network: network, isHost: isHost))
    }
    var body: some View {
        if viewModel.hasEnded {
            SamrahDialog(title: "انتهت الجلسة",
                         message: "المضيف طلع أو انقطع الاتصال") {
                Button("رجوع", action: leave)
                    .buttonStyle(.gold)
                    .accessibilityHint("يرجعك لصفحة الجلسات")
            }
        } else {
            lobby
        }
    }
    
    private var lobby: some View {
        PanelScreen {
            header
        } content: {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 16) {
                        Text(viewModel.title)
                            .font(.samrahTitle)
                            .accessibilityAddTraits(.isHeader)
                            .voiceOverStartsHere()
                        
                        if let message = viewModel.message {
                            Text(message)
                                .font(.samrahBody)
                                .foregroundStyle(Color.samrahSecondaryText)
                                .gatheredText()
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
                .accessibilityHint("يرجعك لقائمة اللاعبين")
            }
        }
        .fullScreenCover(isPresented: $showLeaveDialog) {
            LeaveSessionDialog(isHost: viewModel.isHost,
                               playersCount: viewModel.players.count,
                               onStay: { showLeaveDialog = false },
                               onLeave: {
                                   showLeaveDialog = false
                                   leave()
                               })
        }
        .fullScreenCover(isPresented: $showNarratorDialog) {
            narratorDialog
        }
        .fullScreenCover(isPresented: $showSignInDialog) {
            SamrahDialog(title: "سجّل دخولك في Game Center",
                         message: "عشان ترسل دعوة برسالة، افتح الإعدادات ثم Game Center، وسجّل دخولك بحساب أبل حقك. وبعدها جرّب مرّة ثانية.") {
                Button("رجوع للجلسة") {
                    showSignInDialog = false
                }
                .buttonStyle(.gold)
                .accessibilityHint("يرجعك لقائمة اللاعبين")
            }
        }
        .task {
            viewModel.openSession()
        }
        .onAppear {
            // Keeps the screen on, because a locked phone drops the connection
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onChange(of: viewModel.hasStarted) {
            if viewModel.hasStarted {
                onStartGame()
            }
        }
        .onChange(of: viewModel.players.count) { oldCount, newCount in
            // VoiceOver announces each new player, and how many are still missing
            if oldCount > 0, newCount > oldCount, let text = viewModel.arrivalText {
                AccessibilityNotification.Announcement(text).post()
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
            
            LeaveButton(action: askToLeave)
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
            Button("ابدأ اللعبة", action: askForNarrator)
                .buttonStyle(.gold)
                .accessibilityHint("تختار من أي جوال يطلع صوت فهد، وبعدها تبدأ اللعبة للكل")
            
            Button("انسخ الكود", action: copyCode)
                .buttonStyle(.purple)
                .accessibilityHint("ينسخ الكود عشان ترسله لربعك")
        } else {
            Button("انسخ الكود", action: copyCode)
                .buttonStyle(.gold)
                .accessibilityHint("ينسخ الكود عشان ترسله لربعك")
            
            ShareLink("مشاركة الكود", item: viewModel.shareText)
                .labelStyle(.titleOnly)
                .buttonStyle(.purple)
                .accessibilityHint("ترسل الكود لربعك برسالة")
        }

        Button("ادعُ ربعك من أي مكان", action: inviteOnline)
            .buttonStyle(.purple)
            .accessibilityHint("تفتح شاشة Game Center وترسل لهم دعوة برسالة، ويدخلون حتى لو مو على نفس النت")
    }

    private func inviteOnline() {
        if !viewModel.inviteOnline() {
            showSignInDialog = true
        }
    }
    
    // MARK: - Fahd's voice

    // The host chooses which phone plays Fahd's voice, then the game starts
    @ViewBuilder
    private var narratorDialog: some View {
        if isChoosingPlayer {
            SamrahDialog(title: "من جوال مين؟",
                         message: "اختر لاعب صوت جواله واضح وما يلبس سماعة") {
                ForEach(viewModel.otherPlayers) { player in
                    Button(player.name) { startGame(narratorID: player.id) }
                        .buttonStyle(.gold)
                        .accessibilityHint("صوت فهد يطلع من جوال \(player.name)، وتبدأ اللعبة")
                }
                Button("رجوع") { isChoosingPlayer = false }
                    .buttonStyle(.purple)
                    .accessibilityHint("يرجعك لسؤال صوت فهد")
            }
        } else {
            SamrahDialog(title: "صوت فهد من جوالك؟",
                         message: "يطلع من جوال واحد عشان ما تتداخل الأصوات. وأي لاعب يقدر يشغّله أو يوقفه من جواله أثناء اللعب.") {
                Button("إيه، من جوالي") { startGame() }
                    .buttonStyle(.gold)
                    .accessibilityHint("صوت فهد يطلع من جوالك، وتبدأ اللعبة")
                Button("من جوال لاعب ثاني") { isChoosingPlayer = true }
                    .buttonStyle(.purple)
                    .accessibilityHint("تختار لاعب يطلع صوت فهد من جواله")
                Button("رجوع") { showNarratorDialog = false }
                    .buttonStyle(.purple)
                    .accessibilityHint("يقفل السؤال ويرجعك لقائمة اللاعبين")
            }
        }
    }

    private func askForNarrator() {
        isChoosingPlayer = false
        showNarratorDialog = true
    }

    private func startGame(narratorID: UUID? = nil) {
        showNarratorDialog = false
        viewModel.startGame(narratorID: narratorID)
    }

    private func copyCode() {
        UIPasteboard.general.string = viewModel.code
        showCopiedAlert = true
    }
    
    // The host ends the session for everyone, so ask first.
    // A player can come back with the same code.
    private func askToLeave() {
        if viewModel.isHost {
            showLeaveDialog = true
        } else {
            leave()
        }
    }
    
    private func leave() {
        viewModel.leave()
        onLeave()
    }
}

#Preview("Host") {
    LobbyView(network: SessionNetwork(), isHost: true, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Player") {
    LobbyView(network: SessionNetwork(), isHost: false, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    LobbyView(network: SessionNetwork(), isHost: true, onLeave: { }, onStartGame: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

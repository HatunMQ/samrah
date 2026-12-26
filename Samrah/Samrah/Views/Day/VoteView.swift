//
//  VoteView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//
import SwiftUI

struct VoteView: View {
    var players: [Player]
    var onConfirm: (UUID) -> Void = { _ in }
    var onTimeUp: () -> Void = {}
    var onLeave: () -> Void = {}
    @State private var selectedID: UUID?
    @State private var secondsLeft = 30
    @State private var narrator = NarratorService()

    private let background = Color(red: 0.07, green: 0.06, blue: 0.15)
    private let card = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)
    private let tile = Color(red: 0.21, green: 0.20, blue: 0.36)
    private let gold = Color(red: 0.95, green: 0.76, blue: 0.36)
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                Image("people")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 70)
                    .accessibilityHidden(true)

                HStack {
                    Spacer()
                    VStack(spacing: 20) {
                        Button {
                            narrator.stop()
                            onLeave()
                        } label: {
                            Text("مغادرة")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 86, height: 44)
                                .background(pill, in: .rect(cornerRadius: 14))
                        }
                        Text(String(format: "%02d:%02d", secondsLeft / 60, secondsLeft % 60))
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.white)
                            .frame(width: 96, height: 50)
                            .background(pill, in: .rect(cornerRadius: 14))
                            .accessibilityLabel("باقي \(secondsLeft) ثانية")
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)

            VStack(spacing: 16) {
                Text("انتهى النقاش تشك في مين؟")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text("صوتك سرّي اختر اسم واحد")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(players) { player in
                            playerButton(player)
                        }
                    }
                }

                GameButton(title: "تأكيد التصويت") {
                    if let selectedID {
                        narrator.stop()
                        onConfirm(selectedID)
                    }
                }
                .disabled(selectedID == nil)
            }
            .padding(.horizontal, 22)
            .padding(.top, 36)
            .padding(.bottom, 16)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(card)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(background.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { narrator.play("voting", fallback: "انتهى النقاش، تشك في مين؟") }
        .onDisappear { narrator.stop() }
        .task {
            while secondsLeft > 0 {
                do { try await Task.sleep(for: .seconds(1)) }
                catch { return }
                secondsLeft -= 1
            }
            onTimeUp()
        }
    }

    private func playerButton(_ player: Player) -> some View {
        let isSelected = selectedID == player.id
        return Button {
            selectedID = player.id
        } label: {
            HStack {
                if isSelected {
                    Image(systemName: "checkmark").accessibilityHidden(true)
                }
                Text(player.name).bold()
            }
            .foregroundStyle(isSelected ? card : .white)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(isSelected ? gold : tile, in: .rect(cornerRadius: 16))
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VoteView(players: ["نورة", "فهد", "أبو علي", "سارة", "بدر", "ريم", "ليان"]
        .map { Player(name: $0) })
}

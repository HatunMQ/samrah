//
//  DiscussionView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//
import SwiftUI

struct DiscussionView: View {
    var onTimeUp: () -> Void = {}
    var onLeave: () -> Void = {}
    @State private var secondsLeft = 120
    @State private var narrator = NarratorService()

    private let background = Color(red: 0.07, green: 0.06, blue: 0.15)
    private let card = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)
    private let message = "عندكم دقيقتين للنقاش كل واحد يقول مين يشك بالثاني وليه"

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
                                .pillStyle(pill, width: 86, height: 44)
                        }
                        Text(String(format: "%02d:%02d", secondsLeft / 60, secondsLeft % 60))
                            .font(.title2.bold().monospacedDigit())
                            .pillStyle(pill, width: 96, height: 50)
                            .accessibilityLabel("باقي \(secondsLeft) ثانية")
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)

            VStack {
                Text("وش سمعتوا؟")
                    .font(.title.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer().frame(height: 100)
                Text(message)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Spacer()
                GameButton(title: "إعادة التعليمات") {
                    playInstructions()
                }
            }
            .padding(.horizontal, 26)
            .padding(.top, 40)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(card)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(background.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { playInstructions() }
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

    private func playInstructions() {
        narrator.play("discussion", fallback: message)
    }
}

private extension View {
    func pillStyle(_ color: Color, width: CGFloat, height: CGFloat) -> some View {
        self.foregroundStyle(.white)
            .frame(width: width, height: height)
            .background(color, in: .rect(cornerRadius: 14))
    }
}

#Preview {
    DiscussionView()
}

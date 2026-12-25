//
//  NightResultView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//

import SwiftUI

struct NightResultView: View {
    var victimName: String?          // nil يعني ما أحد طلع
    var round = "الجولة ١"
    var onContinue: () -> Void = {}
    var onLeave: () -> Void = {}
    @State private var narrator = NarratorService()

    private let background = Color(red: 0.07, green: 0.06, blue: 0.15)
    private let card = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)

    private var title: String {
        if let victimName { return "\(victimName) طلع الليلة" }
        return "ما أحد طلع"
    }

    private var subtitle: String {
        victimName == nil ? "حارس الحارة حمى اللاعب المستهدف" : "دوره يبقى سر لين تنتهي اللعبة"
    }

    private var soundName: String {
        victimName == nil ? "no_one" : "night_result"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(round)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    narrator.stop()
                    onLeave()
                } label: {
                    Text("مغادرة")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(pill, in: .rect(cornerRadius: 14))
                }
            }
            .padding(.horizontal, 24)

            Image("sun")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 90)
                .padding(.bottom, 20)
                .accessibilityHidden(true)

            VStack {
                Text(title)
                    .font(.title.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer().frame(height: 120)
                Text(subtitle)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Spacer()
                GameButton(title: "متابعة") {
                    narrator.stop()
                    onContinue()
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
        .onAppear { narrator.play(soundName, fallback: "\(title). \(subtitle)") }
        .onDisappear { narrator.stop() }
    }
}

#Preview("أحد طلع") {
    NightResultView(victimName: "فهد")
}

#Preview("ما أحد طلع") {
    NightResultView(victimName: nil)
}

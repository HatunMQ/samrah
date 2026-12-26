//
//  SunriseView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//

import SwiftUI

struct SunriseView: View {
    var round = "الجولة الأولى"
    var onContinue: () -> Void = {}
    var onLeave: () -> Void = {}
    @State private var narrator = NarratorService()

    private let night = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                pillText(round)
                Spacer()
                Button {
                    narrator.stop()
                    onLeave()
                } label: {
                    pillText("مغادرة")
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            VStack {
                Text("طلع الصباح")
                    .font(.title.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("يا أهل الحارة عرفتو وش صار الليلة")
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                GameButton(title: "وش صار؟") {
                    narrator.stop()
                    onContinue()
                }
            }
            .padding(.horizontal, 26)
            .padding(.top, 36)
            .padding(.bottom, 16)
            .frame(height: 360)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(night)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .background {
            VStack(spacing: 0) {
                Image("morning")
                    .resizable()
                    .scaledToFit()
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
            }
            .background(night)
            .ignoresSafeArea()
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { narrator.play("morning", fallback: "الصبح.. الكل يصحى") }
        .onDisappear { narrator.stop() }
    }

    private func pillText(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(pill, in: .rect(cornerRadius: 14))
    }
}

#Preview {
    SunriseView()
}

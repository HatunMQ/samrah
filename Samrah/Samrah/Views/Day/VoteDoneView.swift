//
//  VoteDoneView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//
import SwiftUI

struct VoteDoneView: View {
    var timedOut = false
    var onShowResult: () -> Void = {}
    var onLeave: () -> Void = {}

    private let background = Color(red: 0.07, green: 0.06, blue: 0.15)
    private let card = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)

    private var title: String {
        timedOut ? "انتهى وقت التصويت" : "تم تسجيل صوتك"
    }

    private var message: String {
        timedOut ? "ما تسجّل لك صوت هالمرّة"
                 : "ننتظر باقي الأصوات وترا مارح ينكشف تصويتك لأحد"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(action: onLeave) {
                    Text("مغادرة")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(width: 86, height: 44)
                        .background(pill, in: .rect(cornerRadius: 14))
                }
            }
            .padding(.horizontal, 24)

            Image("people")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 70)
                .accessibilityHidden(true)

            VStack {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Spacer()
                GameButton(title: "إظهار النتيجة", action: onShowResult)
            }
            .padding(26)
            .frame(height: 320)
            .background(card, in: .rect(cornerRadius: 32))
            .padding(.horizontal, 10)
            .padding(.top, 70)

            Spacer()
        }
        .background(background.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview("تم التصويت") {
    VoteDoneView()
}

#Preview("انتهى الوقت") {
    VoteDoneView(timedOut: true)
}

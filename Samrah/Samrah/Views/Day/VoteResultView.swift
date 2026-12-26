//
//  VoteResultView.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 17/07/1448 AH.
//
import SwiftUI

struct VoteResultView: View {
    var outName: String?          // nil يعني ما أحد طلع
    var onContinue: () -> Void = {}
    var onLeave: () -> Void = {}
    @State private var narrator = NarratorService()

    private let background = Color(red: 0.07, green: 0.06, blue: 0.15)
    private let card = Color(red: 0.14, green: 0.13, blue: 0.29)
    private let pill = Color(red: 0.28, green: 0.28, blue: 0.47)

    private var title: String {
        if let outName { return "أهل الحارة طلّعوا \(outName)" }
        return "ما أحد طلع"
    }

    private var message: String {
        outName == nil ? "تعادلت الأصوات مرّة ثانية" : "ماراح نكشف الدور إلا في النهاية"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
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
            }
            .padding(.horizontal, 24)

            Image(outName == nil ? "moon" : "people")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 90)
                .accessibilityHidden(true)

            VStack {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(message)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Spacer()
                GameButton(title: "متابعة") {
                    narrator.stop()
                    onContinue()
                }
            }
            .padding(26)
            .frame(height: 320)
            .background(card, in: .rect(cornerRadius: 32))
            .padding(.horizontal, 10)
            .padding(.top, 60)

            Spacer()
        }
        .background(background.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            narrator.play(outName == nil ? "tie" : "voted_out",
                          fallback: "\(title). \(message)")
        }
        .onDisappear { narrator.stop() }
    }
}

#Preview("أحد طلع") {
    VoteResultView(outName: "نورة")
}

#Preview("تعادل") {
    VoteResultView()
}

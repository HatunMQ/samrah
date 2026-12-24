import SwiftUI
import AVFoundation

struct RoleCallView: View {
    var roleName = "حارس الحارة"
    var soundName = "guard_wake"
    var round = 1
    var onLeave: () -> Void = {}

    @State var player: AVAudioPlayer?

    let night = Color(red: 17/255, green: 16/255, blue: 39/255)
    let card = Color(red: 36/255, green: 34/255, blue: 74/255)
    let gold = Color(red: 243/255, green: 200/255, blue: 100/255)

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Text("الجولة \(round.formatted(.number.locale(Locale(identifier: "ar_SA@numbers=arab"))))")
                Spacer()
                Button("مغادرة", action: onLeave)
                    .buttonStyle(.glass)
                    .controlSize(.large)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)

            Image("moon")
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(height: 85)
                .accessibilityHidden(true)

            VStack(spacing: 28) {
                Text("جاء دور \(roleName)")
                    .font(.title.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Text("انتظروا إشارة فهد. التعليمات توصل لصاحب الدور على جواله بس")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineSpacing(6)

                Spacer()

                Button(action: playSound) {
                    Text("إعادة النداء")
                        .font(.headline)
                        .foregroundStyle(night)
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glassProminent)
                .tint(gold)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 26)
            .padding(.top, 36)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(card)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .padding(.top, 8)
        .background(night.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.colorScheme, .dark)
        .onAppear(perform: playSound)
        .onDisappear { player?.stop() }
    }

    func playSound() {
        guard let url = Bundle.main.url(forResource: soundName, withExtension: "mp3") else {
            print("ما لقيت ملف الصوت: \(soundName).mp3")
            return
        }
        // يشتغل حتى لو الجوال على الصامت
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
    }
}

#Preview {
    RoleCallView()
}
#Preview("القصاص") {
    RoleCallView(roleName: "قصاص الأثر", soundName: "tracker_wake")
}

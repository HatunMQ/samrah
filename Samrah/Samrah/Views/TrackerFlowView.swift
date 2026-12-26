import SwiftUI
import AVFoundation

struct TrackerFlowView: View {
    enum Step { case call, pick, result }

    var isTracker = true
    var round = 1
    var onFinished: () -> Void = {}

    @State var model = TrackerViewModel()
    @State var step = Step.call
    @State var player: AVAudioPlayer?

    let night = Color(red: 17/255, green: 16/255, blue: 39/255)
    let gold = Color(red: 243/255, green: 200/255, blue: 100/255)

    var body: some View {
        switch step {
        case .call:
            RoleCallView(roleName: "قصاص الأثر", soundName: "tracker_wake",
                         round: round, onLeave: onFinished)
                .task {
                    guard await wait(10) else { return }
                    if isTracker {
                        step = .pick
                    } else {
                        guard await wait(20) else { return }
                        onFinished()
                    }
                }
        case .pick:
            screen {
                Text("مين تبي تفحص؟").font(.title.bold())
                Text("اختر لاعب، بنقول لك فريقه بس")
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                        ForEach(model.players, id: \.self) { playerButton($0) }
                    }
                }
                mainButton("تأكيد الفحص") { step = .result }
                    .disabled(model.selected == nil)
            }
            .task {
                // مدة الاختيار ٤٥ ثانية
                guard await wait(35) else { return }
                AccessibilityNotification.Announcement("باقي عشر ثواني").post()
                guard await wait(10) else { return }
                onFinished()
            }
        case .result:
            screen {
                Text("نتيجة الفحص").font(.title.bold())
                Text(model.resultText).font(.title3)
                Spacer()
                mainButton("إخفاء النتيجة", action: onFinished)
            }
            .onAppear { play(model.resultSound) }
            .onDisappear { player?.stop() }
        }
    }

    func screen<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                Button("مغادرة", action: onFinished)
                    .buttonStyle(.glass)
            }
            .padding(.horizontal, 24)

            Image("lens")
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(height: 80)
                .accessibilityHidden(true)

            VStack(spacing: 20) { content() }
                .foregroundStyle(.white)
                .padding(22)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(red: 36/255, green: 34/255, blue: 74/255),
                            in: RoundedRectangle(cornerRadius: 32))
        }
        .background(night.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.colorScheme, .dark)
    }

    func mainButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(night)
                .frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.glassProminent)
        .tint(gold)
    }

    func playerButton(_ name: String) -> some View {
        let isSelected = model.selected == name
        return Button {
            model.selected = name
        } label: {
            Text(isSelected ? "✓ \(name)" : name)
                .font(.headline)
                .foregroundStyle(isSelected ? night : .white)
                .frame(maxWidth: .infinity, minHeight: 64)
                .glassEffect(.regular.tint(isSelected ? gold : .white.opacity(0.08))
                    .interactive(), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    func play(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
    }

    func wait(_ seconds: Int) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}

#Preview {
    TrackerFlowView()
}

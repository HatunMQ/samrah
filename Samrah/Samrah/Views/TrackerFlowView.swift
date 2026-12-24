import SwiftUI

struct TrackerFlowView: View {
    enum Step { case call, pick, result }

    var isTracker = true          // false = لاعب عادي
    var players = ["نورة", "فهد", "أبو علي", "سارة", "بدر", "ريم", "ليان"]
    var gang = ["نورة"]           // بيانات تجريبية
    var round = 1
    var onFinished: () -> Void = {}   // ينتقلون كلهم

    @State var step = Step.call
    @State var selected: String?

    let night = Color(red: 17/255, green: 16/255, blue: 39/255)
    let gold = Color(red: 243/255, green: 200/255, blue: 100/255)

    var body: some View {
        switch step {
        case .call:
            RoleCallView(roleName: "قصاص الأثر",
                         soundName: "tracker_wake",
                         round: round,
                         onLeave: onFinished)
                .task {
                    guard await wait(10) else { return }
                    if isTracker {
                        step = .pick
                    } else {
                        // للتجربة بس. الحقيقي ينتظر إشارة من جوال القصاص
                        guard await wait(20) else { return }
                        onFinished()
                    }
                }
        case .pick:
            screen {
                Text("مين تبي تفحص؟").font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("اختر لاعب، بنقول لك فريقه بس").opacity(0.8)
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                              spacing: 10) {
                        ForEach(players, id: \.self) { name in
                            playerButton(name)
                        }
                    }
                }
                mainButton("تأكيد الفحص") { step = .result }
                    .disabled(selected == nil)
            }
            .task {
                guard await wait(35) else { return }
                AccessibilityNotification.Announcement("باقي عشر ثواني").post()
                guard await wait(10) else { return }
                onFinished()
            }
        case .result:
            screen {
                Text("نتيجة الفحص").font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(resultText).font(.title3)
                Spacer()
                mainButton("إخفاء النتيجة", action: onFinished)
            }
        }
    }

    var resultText: String {
        guard let selected else { return "" }
        return gang.contains(selected)
            ? "\(selected) من العصابة"
            : "\(selected) من أهل الحارة"
    }

    func screen<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 24) {
            Image("lens")
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(height: 80)
                .accessibilityHidden(true)

            VStack(spacing: 20) { content() }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 22)
                .padding(.top, 32)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                        .fill(Color(red: 36/255, green: 34/255, blue: 74/255))
                        .ignoresSafeArea(edges: .bottom)
                )
        }
        .padding(.top, 48)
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
        let isSelected = selected == name
        return Button {
            selected = name
        } label: {
            Text(name)
                .font(.headline)
                .foregroundStyle(isSelected ? night : .white)
                .frame(maxWidth: .infinity, minHeight: 64)
                .glassEffect(.regular.tint(isSelected ? gold : .white.opacity(0.08))
                    .interactive(), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    func wait(_ seconds: Int) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}

#Preview("القصاص") {
    TrackerFlowView()
}

#Preview("لاعب عادي") {
    TrackerFlowView(isTracker: false)
}

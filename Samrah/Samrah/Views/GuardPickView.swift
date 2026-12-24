import SwiftUI

struct GuardPickView: View {
    // الأسماء تجي من برا، وهذي للمعاينة بس
    var players = ["فيصل", "نورة", "فهد", "أبو علي", "سارة", "بدر", "ريم", "ليان"]
    var myName = "فيصل"
    var lastProtected: String? = "بدر"
    var onConfirm: (String) -> Void = { _ in }
    var onLeave: () -> Void = {}

    @State var selected: String?

    let night = Color(red: 17/255, green: 16/255, blue: 39/255)
    let card = Color(red: 36/255, green: 34/255, blue: 74/255)
    let tile = Color(red: 53/255, green: 51/255, blue: 90/255)
    let gold = Color(red: 243/255, green: 200/255, blue: 100/255)

    let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                Button("مغادرة", action: onLeave)
                    .buttonStyle(.glass)
                    .controlSize(.large)
            }
            .padding(.horizontal, 24)

            Image("shield")
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(height: 85)
                .accessibilityHidden(true)

            VStack(spacing: 16) {
                ScrollView {
                    VStack(spacing: 20) {
                        Text("مين تبي تحمي؟")
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)

                        Text(hint)
                            .font(.subheadline)
                            .opacity(0.8)

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(players, id: \.self) { name in
                                playerButton(name)
                            }
                        }
                    }
                    .padding(.top, 32)
                }

                Button {
                    if let selected { onConfirm(selected) }
                } label: {
                    Text("تأكيد الحماية")
                        .font(.headline)
                        .foregroundStyle(night)
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glassProminent)
                .tint(gold)
                .disabled(selected == nil)
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 22)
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
    }

    var hint: String {
        var text = "تقدر تحمي نفسك."
        if let lastProtected {
            text += " ما تقدر تختار \(lastProtected) ليلتين ورا بعض."
        }
        return text
    }

    func playerButton(_ name: String) -> some View {
        let isSelected = selected == name
        let isBlocked = lastProtected == name
        let note = isBlocked ? "محمي الليلة الماضية" : (name == myName ? "أنت" : nil)

        return Button {
            selected = name
        } label: {
            VStack(spacing: 2) {
                HStack {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .accessibilityHidden(true)
                    }
                    Text(name).font(.headline)
                }
                if let note {
                    Text(note).font(.caption)
                }
            }
            .foregroundStyle(isSelected ? night : .white)
            .frame(maxWidth: .infinity, minHeight: 64)
            .glassEffect(.regular.tint(isSelected ? gold : tile).interactive(),
                         in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(isBlocked)
        .opacity(isBlocked ? 0.6 : 1)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    GuardPickView()
}

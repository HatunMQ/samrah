import SwiftUI

// Small card that shows a player's picture, name, and an optional line below
struct PlayerCard: View {
    let name: String
    let avatar: String
    let subtitle: String?

    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline) private var avatarSize: CGFloat = 36

    var body: some View {
        HStack(spacing: 8) {
            Image(decorative: avatar)
                .resizable()
                .scaledToFill()
                .frame(width: avatarSize, height: avatarSize)
                .clipShape(.circle)

            VStack(spacing: 2) {
                Text(name)
                    .font(.samrahPlayerName)
                    .foregroundStyle(Color.samrahText)

                if let subtitle {
                    Text(subtitle)
                        .font(.samrahCaption)
                        .foregroundStyle(Color.samrahSecondaryText)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(minHeight: 57)
        .background(Color.samrahField, in: .rect(cornerRadius: 16))
        // VoiceOver reads the name and subtitle together
        .accessibilityElement(children: .combine)
    }
}

#Preview("Default") {
    VStack(spacing: 10) {
        PlayerCard(name: "فيصل", avatar: "avatar1", subtitle: "المضيف")
        PlayerCard(name: "نورة", avatar: "avatar2", subtitle: nil)
    }
    .frame(width: 173)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
    .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    VStack(spacing: 10) {
        PlayerCard(name: "فيصل", avatar: "avatar1", subtitle: "المضيف")
        PlayerCard(name: "نورة", avatar: "avatar2", subtitle: nil)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.samrahPanel)
    .environment(\.layoutDirection, .rightToLeft)
    .dynamicTypeSize(.accessibility3)
}

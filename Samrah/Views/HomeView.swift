import SwiftUI

struct HomeView: View {

    let profile: PlayerProfile

    // MARK: - Navigation

    let onSettings: () -> Void

    let onHowToPlay: () -> Void

    let onStartGame: () -> Void

    @Environment(\.dynamicTypeSize)
    private var typeSize

    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline)
    private var avatarSize: CGFloat = 42

    var body: some View {

        PanelScreen {

            VStack(spacing: 18) {

                // MARK: - Header

                HStack {

                    playerInformation

                    Spacer()

                    settingsButton
                }
                .padding(.horizontal, 22)

                // MARK: - Character

                FahdHeader()
            }

        } content: {

            VStack(spacing: 12) {

                // Scrolls only when the text gets too large to fit
                ScrollView {

                    gameCard
                }
                .defaultScrollAnchor(.center, for: .alignment)
                .scrollBounceBehavior(.basedOnSize)

                // MARK: - Start Game

                Button("يلا نبدأ", action: onStartGame)
                    .buttonStyle(.gold)
                    .accessibilityHint("تسوي جلسة جديدة أو تدخل جلسة ربعك")
            }
        }
    }

    // MARK: - Player Information

    private var playerInformation: some View {

        HStack(spacing: 10) {

            Image(decorative: profile.avatar.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: avatarSize, height: avatarSize)
                .clipShape(Circle())
                .overlay {

                    Circle()
                        .stroke(
                            Color.samrahGoldButton,
                            lineWidth: 2
                        )
                }

            Text("هلا، \(profile.name)")
                .font(.samrahPlayerName)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .glassEffect(.regular.tint(.samrahPurpleButton),
                     in: .rect(cornerRadius: 19))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .voiceOverStartsHere()
    }

    // MARK: - Settings

    private var settingsButton: some View {

        Button(action: onSettings) {

            Image(systemName: "gearshape.fill")
                .font(.samrahButton)
                .padding(12)
                .frame(minWidth: 46, minHeight: 46)
                .glassEffect(.regular.tint(.samrahPurpleButton).interactive(),
                             in: .rect(cornerRadius: 19))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("الإعدادات")
        .accessibilityHint(
            "فتح إعدادات سمرة"
        )
    }

    // MARK: - Game Card

    private var gameCard: some View {

        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(
                VStackLayout(spacing: 16)
            )
            : AnyLayout(
                HStackLayout(spacing: 12)
            )

        return layout {

            Image(decorative: "home_door")
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(maxWidth: 155)

            VStack(spacing: 18) {

                Text("أهل الحارة")
                    .font(.samrahTitle)
                    .accessibilityAddTraits(.isHeader)

                // How To Play

                Button("كيف نلعب؟", action: onHowToPlay)
                    .buttonStyle(.gold)
                    .accessibilityLabel(
                        "كيف نلعب أهل الحارة؟"
                    )
                    .accessibilityHint(
                        "فتح تعليمات اللعبة والأدوار وخصوصية الصوت"
                    )
            }
            .padding(.vertical, 18)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
    }
}

// MARK: - Preview

#Preview("Default") {

    HomeView(
        profile: PlayerProfile(name: "فيصل", avatar: .boy),
        onSettings: { },
        onHowToPlay: { },
        onStartGame: { }
    )
    .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {

    HomeView(
        profile: PlayerProfile(name: "فيصل", avatar: .boy),
        onSettings: { },
        onHowToPlay: { },
        onStartGame: { }
    )
    .environment(\.layoutDirection, .rightToLeft)
    .dynamicTypeSize(.accessibility3)
}

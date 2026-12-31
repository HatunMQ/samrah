import SwiftUI

// The two characters to choose from. Used in the profile page and the settings.
struct CharacterPicker: View {
    let selected: PlayerProfile.Avatar
    let onSelect: (PlayerProfile.Avatar) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline) private var avatarSize: CGFloat = 82

    var body: some View {
        // Side by side, or stacked when the user's text size is very large
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ForEach(PlayerProfile.Avatar.allCases, id: \.self) { avatar in
                characterButton(avatar)
            }
        }
    }

    private func characterButton(_ avatar: PlayerProfile.Avatar) -> some View {
        let isSelected = selected == avatar

        return Button {
            onSelect(avatar)
        } label: {
            VStack(spacing: 12) {
                Image(decorative: avatar.imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: avatarSize, height: avatarSize)
                    .clipShape(.circle)

                Text(avatar.label)
                    .font(.samrahPlayerName)
            }
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
            .background(Color.samrahField, in: .rect(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(isSelected ? Color.samrahGoldButton : .clear, lineWidth: 2)
            }
            // A second sign besides the color
            .overlay(alignment: .topLeading) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.samrahButton)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.samrahButtonText, Color.samrahGoldButton)
                        .padding(10)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(avatar.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    CharacterPicker(selected: .girl) { _ in }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Color.samrahText)
        .background(Color.samrahPanel)
        .environment(\.layoutDirection, .rightToLeft)
}

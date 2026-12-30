import SwiftUI

// Asks the player for a name and a character
struct ProfileView: View {
    @Bindable var viewModel: ProfileViewModel
    let onSaved: () -> Void
    let onBack: () -> Void

    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline) private var avatarSize: CGFloat = 82

    var body: some View {
        PanelScreen {
            Image(decorative: "header_towers")
                .resizable()
                .scaledToFit()
                // Tucks the bottom of the wall behind the panel
                .padding(.bottom, -25)
        } content: {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("وش نناديك؟")
                            .font(.samrahTitle)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .accessibilityAddTraits(.isHeader)
                            .voiceOverStartsHere()

                        nameField

                        Text("اختر شخصيتك")
                            .font(.samrahPlayerName)
                            .accessibilityAddTraits(.isHeader)

                        characters
                    }
                    // Keeps the gold border from being cut
                    .padding(2)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)

                Button("ادخل سمرة") {
                    isTyping = false
                    viewModel.save()
                    onSaved()
                }
                .buttonStyle(.gold)
                .disabled(!viewModel.canSave)
                .accessibilityHint(viewModel.canSave
                                   ? "يحفظ اسمك وشخصيتك ويدخلك الصفحة الرئيسية"
                                   : "مقفل، اكتب اسمك أول")

                Button("رجوع", action: onBack)
                    .buttonStyle(.purple)
                    .accessibilityHint("العودة إلى الصفحة السابقة")
            }
        }
        // Keeps the buttons still behind the keyboard, unless the text is very large
        .ignoresSafeArea(typeSize.isAccessibilitySize ? [] : .keyboard)
        // Tapping anywhere else closes the keyboard
        .onTapGesture { isTyping = false }
    }

    // MARK: - Name

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("اسمك في اللعبة")
                .font(.samrahPlayerName)
                // The text field already says it
                .accessibilityHidden(true)

            TextField("اسمك في اللعبة",
                      text: $viewModel.draft.name,
                      prompt: Text("مثل فيصل ..").foregroundStyle(Color.samrahSecondaryText))
                .font(.samrahBody)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: 57)
                .background(Color.samrahField, in: .rect(cornerRadius: 16))
                .accessibilityLabel("اسمك في اللعبة، مطلوب")
                .accessibilityHint("اكتب اسم أو لقب عشان تقدر تكمّل")

            Text("يكفي لقب. ينحفظ على جهازك وما ينرسل لنا.")
                .font(.samrahCaption)
                .foregroundStyle(Color.samrahSecondaryText)
        }
    }

    // MARK: - Characters

    // Side by side, or stacked when the user's text size is very large
    private var characters: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        return layout {
            ForEach(PlayerProfile.Avatar.allCases, id: \.self) { avatar in
                characterButton(avatar)
            }
        }
    }

    private func characterButton(_ avatar: PlayerProfile.Avatar) -> some View {
        let isSelected = viewModel.draft.avatar == avatar

        return Button {
            isTyping = false
            viewModel.draft.avatar = avatar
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

#Preview("Default") {
    ProfileView(viewModel: ProfileViewModel(), onSaved: { }, onBack: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    ProfileView(viewModel: ProfileViewModel(), onSaved: { }, onBack: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

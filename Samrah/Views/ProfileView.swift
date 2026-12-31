import SwiftUI

// Asks the player for a name and a character
struct ProfileView: View {
    @Bindable var viewModel: ProfileViewModel
    let onSaved: () -> Void
    let onBack: () -> Void

    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        PanelScreen {
            ZStack(alignment: .topLeading) {
                Image(decorative: "header_towers")
                    .resizable()
                    .scaledToFit()
                    // Tucks the bottom of the wall behind the panel
                    .padding(.bottom, -25)

                BackButton(hint: "يرجعك لصفحة الترحيب", action: onBack)
                    .padding(.horizontal, 24)
            }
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

                        CharacterPicker(selected: viewModel.draft.avatar) { avatar in
                            isTyping = false
                            viewModel.draft.avatar = avatar
                        }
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
            }
        }
        // Keeps the buttons still behind the keyboard, unless the text is very large
        .ignoresSafeArea(typeSize.isAccessibilitySize ? [] : .keyboard)
        // Tapping anywhere else closes the keyboard
        .onTapGesture { isTyping = false }
        // VoiceOver: the two-finger scrub gesture goes back too
        .accessibilityAction(.escape, onBack)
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
                .multilineTextAlignment(.trailing)
                .environment(\.layoutDirection, .leftToRight)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: 57)
                .background(Color.samrahField, in: .rect(cornerRadius: 16))
                .accessibilityLabel("اسمك في اللعبة، مطلوب")
                .accessibilityHint("اكتب اسم عشان تقدر تكمّل")

        }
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

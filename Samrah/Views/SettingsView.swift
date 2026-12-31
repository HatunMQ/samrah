import SwiftUI

// The player's name, character, sound, and vibration. Every change saves itself.
struct SettingsView: View {

    @Bindable var profileViewModel: ProfileViewModel

    let onClose: () -> Void

    @State private var settings = SettingsViewModel()

    @State private var isChoosingCharacter = false

    // True when VoiceOver should say that the character changed
    @State private var characterChanged = false

    @FocusState private var nameFocused: Bool

    @Environment(\.dynamicTypeSize)
    private var typeSize

    // Grows with the user's text size setting
    @ScaledMetric(relativeTo: .headline)
    private var avatarSize: CGFloat = 68

    var body: some View {

        ZStack {

            // MARK: - Background

            Color.samrahBackground
                .ignoresSafeArea()

            VStack(spacing: 20) {

                header

                ScrollView {

                    VStack(
                        alignment: .leading,
                        spacing: 28
                    ) {

                        playerCard

                        // MARK: - Section Title

                        Text("الصوت والاهتزاز")
                            .font(.samrahPlayerName)
                            .accessibilityAddTraits(.isHeader)

                        soundSettings
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 2)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .foregroundStyle(Color.samrahText)
        // Tapping anywhere else closes the keyboard
        .onTapGesture { nameFocused = false }
        // Saves the name when the player presses "تم" or leaves the field
        .onChange(of: nameFocused) {

            if !nameFocused { saveName() }
        }
        // Also saves it if the page closes while typing
        .onDisappear { saveName() }
        .accessibilityAction(.escape, onClose)
        .sheet(
            isPresented: $isChoosingCharacter,
            onDismiss: announceCharacter
        ) {

            characterSheet
        }
    }

    // MARK: - Saving

    private func saveName() {

        if profileViewModel.saveName() {

            announce("انحفظ اسمك")
        }
    }

    private func selectCharacter(_ avatar: PlayerProfile.Avatar) {

        characterChanged = avatar != profileViewModel.profile.avatar

        profileViewModel.saveAvatar(avatar)

        isChoosingCharacter = false
    }

    // Waits for the sheet to close, so VoiceOver isn't interrupted
    private func announceCharacter() {

        guard characterChanged else { return }

        characterChanged = false

        announce("صارت شخصيتك \(profileViewModel.profile.avatar.label)")
    }

    private func announce(_ text: String) {

        var announcement = AttributedString(text)

        announcement.accessibilitySpeechAnnouncementPriority = .high

        AccessibilityNotification.Announcement(announcement).post()
    }

    // MARK: - Header

    private var header: some View {

        HStack {

            BackButton(hint: "يرجعك للصفحة الرئيسية", action: onClose)

            Spacer()

            Text("إعدادات سمرة")
                .font(.samrahTitle)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .voiceOverStartsHere()

            Spacer()

            // Keeps the title in the middle
            Color.clear
                .frame(width: 46, height: 46)
                .accessibilityHidden(true)
        }
    }

    // MARK: - Player Card

    private var playerCard: some View {

        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 16))
            : AnyLayout(HStackLayout(spacing: 14))

        return layout {

            characterButton

            nameField
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
    }

    // MARK: - Character
    private var characterButton: some View {

        Button {

            nameFocused = false

            isChoosingCharacter = true

        } label: {

            Image(decorative: profileViewModel.draft.avatar.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: avatarSize, height: avatarSize)
                .clipShape(Circle())
                .overlay {

                    Circle()
                        .stroke(
                            Color.samrahGoldButton,
                            lineWidth: 3
                        )
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("شخصيتك")
        .accessibilityValue(profileViewModel.draft.avatar.label)
        .accessibilityHint("اضغط عشان تغيّرها")
    }

    // A small window from the bottom. Choosing a character saves it and closes the window.
    private var characterSheet: some View {

        ScrollView {

            VStack(spacing: 20) {

                Text("اختر شخصيتك")
                    .font(.samrahTitle)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .voiceOverStartsHere()

                CharacterPicker(
                    selected: profileViewModel.draft.avatar,
                    onSelect: selectCharacter
                )
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Color.samrahText)
        .presentationDetents(
            typeSize.isAccessibilitySize ? [.large] : [.medium]
        )
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.samrahPanel)
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Name

    private var nameField: some View {

        VStack(
            alignment: .leading,
            spacing: 6
        ) {

            Text("اسم اللاعب")
                .font(.samrahCaption)
                .foregroundStyle(Color.samrahSecondaryText)
                // The text field already says it
                .accessibilityHidden(true)

            TextField(
                "اسم اللاعب",
                text: $profileViewModel.draft.name
            )
            .font(.samrahPlayerName)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .focused($nameFocused)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 46)
            // The darker box shows that the name can be edited
            .background(Color.samrahPanel, in: .rect(cornerRadius: 14))
            .accessibilityLabel("اسم اللاعب")
            .accessibilityHint("اضغط عشان تغيّره")
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Sound Settings

    private var soundSettings: some View {

        VStack(spacing: 0) {

            settingsToggle(
                title: "صوت فهد",
                icon: "speaker.wave.2.fill",
                hint: "يشغّل أو يوقف صوت الراوي من جوالك",
                isOn: $settings.narratorEnabled
            )

            divider

            // Controls the night sound and the winning music
            settingsToggle(
                title: "المؤثرات الصوتية",
                icon: "waveform",
                hint: "صوت هادي بالليل، وموسيقى لما تنتهي اللعبة",
                isOn: $settings.soundEffectsEnabled
            )

            divider

            settingsToggle(
                title: "الاهتزاز",
                icon: "iphone.radiowaves.left.and.right",
                hint: "يهتز جوالك مع أحداث اللعبة",
                isOn: $settings.vibrationEnabled
            )
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
    }

    // MARK: - Reusable Toggle

    private func settingsToggle(
        title: String,
        icon: String,
        hint: String,
        isOn: Binding<Bool>
    ) -> some View {

        Toggle(isOn: isOn) {

            HStack(spacing: 14) {

                Image(systemName: icon)
                    .font(.samrahButton)
                    .foregroundStyle(Color.samrahSecondaryText)
                    .frame(minWidth: 28)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.samrahBody)
            }
        }
        .toggleStyle(.switch)
        .tint(Color.samrahGoldButtonDark)
        .frame(minHeight: 64)
        .accessibilityLabel(Text(title))
        .accessibilityHint(hint)
    }

    // MARK: - Divider

    private var divider: some View {

        Divider()
            .overlay(
                Color.samrahSecondaryText.opacity(0.2)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

#Preview("Default") {

    SettingsView(profileViewModel: ProfileViewModel(), onClose: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {

    SettingsView(profileViewModel: ProfileViewModel(), onClose: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

import SwiftUI

struct SettingsView: View {

    @Bindable var profileViewModel: ProfileViewModel

    let onClose: () -> Void

    @State private var settings = SettingsViewModel()

    @State private var editingName = false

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

                // MARK: - Save Button

                Button("حفظ التغييرات") {

                    nameFocused = false

                    settings.saveSettings()

                    profileViewModel.save()

                    onClose()
                }
                .buttonStyle(.gold)
                .disabled(!profileViewModel.canSave)
                .accessibilityHint(
                    "حفظ الإعدادات والعودة إلى الصفحة الرئيسية"
                )
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .foregroundStyle(Color.samrahText)
        .onDisappear {

            settings.stopAudio()
        }
        .accessibilityAction(.escape) {

            closeWithoutSaving()
        }
        .alert(
            "وصّل سماعتك أول",
            isPresented: $settings.showAudioAlert
        ) {

            Button("حسنًا", role: .cancel) {}

        } message: {

            Text(
                "تأكد إن الصوت يطلع من سماعتك ثم جرّب مرة ثانية."
            )
        }
    }

    private func closeWithoutSaving() {

        nameFocused = false

        profileViewModel.cancelChanges()

        onClose()
    }

    // MARK: - Header

    private var header: some View {

        HStack {

            Button(action: closeWithoutSaving) {

                Image(systemName: "chevron.backward")
                    .font(.samrahButton)
                    .padding(12)
                    .frame(minWidth: 46, minHeight: 46)
                    .glassEffect(.regular.tint(.samrahPurpleButton).interactive(),
                                 in: .rect(cornerRadius: 19))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("رجوع")
            .accessibilityHint(
                "العودة بدون حفظ التغييرات"
            )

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

            VStack(
                alignment: .leading,
                spacing: 6
            ) {

                Text("اسم اللاعب")
                    .font(.samrahCaption)
                    .foregroundStyle(Color.samrahSecondaryText)

                if editingName {

                    TextField(
                        "اسم اللاعب",
                        text: $profileViewModel.draft.name
                    )
                    .font(.samrahPlayerName)
                    .autocorrectionDisabled()
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit {

                        if profileViewModel.canSave {

                            editingName = false
                        }

                        nameFocused = false
                    }
                    .accessibilityLabel("تعديل اسم اللاعب")

                } else {

                    Text(profileViewModel.draft.name)
                        .font(.samrahPlayerName)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)

            Button(editingName ? "تم" : "تعديل") {

                editingName.toggle()

                nameFocused = editingName
            }
            .buttonStyle(.purple)
            // As wide as its text, not the whole screen
            .fixedSize(horizontal: true, vertical: false)
            .disabled(
                editingName && !profileViewModel.canSave
            )
            .accessibilityLabel(
                editingName
                ? "إنهاء تعديل الاسم"
                : "تعديل اسم اللاعب"
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color.samrahField, in: .rect(cornerRadius: 19))
    }

    // MARK: - Sound Settings

    private var soundSettings: some View {

        VStack(spacing: 0) {

            settingsToggle(
                title: "صوت فهد",
                icon: "speaker.wave.2.fill",
                isOn: $settings.narratorEnabled
            )

            divider

            settingsToggle(
                title: "المؤثرات الصوتية",
                icon: "waveform",
                isOn: $settings.soundEffectsEnabled
            )

            divider

            settingsToggle(
                title: "الاهتزاز",
                icon: "iphone.radiowaves.left.and.right",
                isOn: $settings.vibrationEnabled
            )

            divider

            // MARK: - Private Audio Button

            Button {

                settings.testPrivateAudio()

            } label: {

                HStack(spacing: 14) {

                    rowLabel(
                        title: "اختبار الصوت الخاص",
                        icon: "headphones"
                    )

                    Spacer()

                    Image(systemName: "chevron.forward")
                        .font(.samrahCaption)
                        .foregroundStyle(Color.samrahSecondaryText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("اختبار الصوت الخاص")
            .accessibilityHint(
                "تشغيل عينة صوتية للتأكد من مكان خروج الصوت"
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
        isOn: Binding<Bool>
    ) -> some View {

        Toggle(isOn: isOn) {

            rowLabel(title: title, icon: icon)
        }
        .toggleStyle(.switch)
        .tint(Color.samrahGoldButtonDark)
        .frame(minHeight: 64)
        .accessibilityLabel(Text(title))
    }

    private func rowLabel(
        title: String,
        icon: String
    ) -> some View {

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

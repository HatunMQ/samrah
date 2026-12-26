import SwiftUI

struct SettingsView: View {

    @EnvironmentObject private var model: SamrahViewModel

    @StateObject private var settings = SettingsViewModel()

    @State private var editingName = false

    @FocusState private var nameFocused: Bool

    @Environment(\.dynamicTypeSize)
    private var typeSize

    var body: some View {

        ZStack {

            // MARK: - Background

            Color.night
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
                            .font(.headline)
                            .foregroundStyle(.white)
                            .accessibilityAddTraits(.isHeader)

                        soundSettings
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 2)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)

                // MARK: - Save Button

                Button {

                    nameFocused = false

                    settings.saveSettings()

                    model.save()

                } label: {

                    Text("حفظ التغييرات")
                }
                .buttonStyle(
                    SamrahActionStyle(primary: true)
                )
                .disabled(model.draft.cleanName.isEmpty)
                .accessibilityHint(
                    "حفظ الإعدادات والعودة إلى الصفحة الرئيسية"
                )
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .preferredColorScheme(.dark)

        .onDisappear {
            settings.stopAudio()
        }

        .accessibilityAction(.escape) {
            model.closeSettings()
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

    // MARK: - Header

    private var header: some View {

        HStack {

            Button {

                nameFocused = false

                model.closeSettings()

            } label: {

                Image(systemName: "chevron.backward")
                    .font(.system(size: 20, weight: .semibold))
            }
            .buttonStyle(
                SamrahActionStyle(compact: true)
            )
            .accessibilityLabel("رجوع")
            .accessibilityHint(
                "العودة بدون حفظ التغييرات"
            )

            Spacer()

            Text("إعدادات سمرة")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .screenHeading()

            Spacer()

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

            Pixel(model.draft.avatar.rawValue)
                .frame(width: 68, height: 68)
                .clipShape(Circle())
                .overlay {

                    Circle()
                        .stroke(
                            Color.gold,
                            lineWidth: 3
                        )
                }
                .accessibilityHidden(true)

            VStack(
                alignment: .leading,
                spacing: 6
            ) {

                Text("اسم اللاعب")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if editingName {

                    TextField(
                        "اسم اللاعب",
                        text: $model.draft.name
                    )
                    .font(.headline)
                    .keyboardType(.default)
                    .autocorrectionDisabled()
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit {

                        if !model.draft.cleanName.isEmpty {
                            editingName = false
                        }

                        nameFocused = false
                    }
                    .accessibilityLabel("تعديل اسم اللاعب")

                } else {

                    Text(model.draft.name)
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)

            Button {

                editingName.toggle()

                nameFocused = editingName

            } label: {

                Text(editingName ? "تم" : "تعديل")
            }
            .buttonStyle(
                SamrahActionStyle(compact: true)
            )
            .disabled(
                editingName &&
                model.draft.cleanName.isEmpty
            )
            .accessibilityLabel(
                editingName
                ? "إنهاء تعديل الاسم"
                : "تعديل اسم اللاعب"
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .samrahGlass()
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

                    Image(systemName: "headphones")
                        .font(.system(size: 21))
                        .foregroundStyle(
                            Color.white.opacity(0.8)
                        )
                        .frame(width: 28)
                        .accessibilityHidden(true)

                    Text("اختبار الصوت الخاص")
                        .font(.body)
                        .foregroundStyle(.white)

                    Spacer()

                    Image(systemName: "chevron.forward")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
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
        .samrahGlass()
    }

    // MARK: - Reusable Toggle

    private func settingsToggle(
        title: String,
        icon: String,
        isOn: Binding<Bool>
    ) -> some View {

        Toggle(isOn: isOn) {

            HStack(spacing: 14) {

                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(
                        Color.white.opacity(0.8)
                    )
                    .frame(width: 28)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.body)
                    .foregroundStyle(.white)
            }
        }
        .toggleStyle(.switch)
        .tint(Color.gold)
        .frame(minHeight: 64)
        .accessibilityLabel(Text(title))
    }

    // MARK: - Divider

    private var divider: some View {

        Divider()
            .overlay(
                Color.white.opacity(0.12)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

#Preview {

    SettingsPreview()
}

private struct SettingsPreview: View {

    @StateObject private var model = SamrahViewModel()

    var body: some View {

        SettingsView()
            .environmentObject(model)
            .environment(\.layoutDirection, .rightToLeft)
            .preferredColorScheme(.dark)
            .onAppear {

                model.draft.name = "فيصل"

                model.draft.avatar = .boy
            }
    }
}

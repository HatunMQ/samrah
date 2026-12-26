import SwiftUI

struct ProfileView: View {

    @EnvironmentObject private var model: SamrahViewModel

    @State private var deleting = false

    @Environment(\.dynamicTypeSize) private var typeSize

    @FocusState private var typing: Bool

    var editing = false

    var body: some View {

        SceneLayout(heightRatio: typing ? 0.05 : 0.19) {

            Color.clear

        } content: {

            VStack(alignment: .leading, spacing: 20) {

                // MARK: - Title

                Text(editing ? "إعدادات سمرة" : "وش نناديك؟")
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity)
                    .screenHeading()

                Spacer(minLength: 0)

                // MARK: - Player Name

                Text("اسمك في اللعبة")
                    .font(.headline)
                    .accessibilityHidden(true)

                TextField("مثل فيصل ..", text: $model.draft.name)
                    .keyboardType(.default)
                    .multilineTextAlignment(.leading)
                    .environment(\.layoutDirection, .rightToLeft)
                    .autocorrectionDisabled()
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit {
                        typing = false
                    }
                    .padding()
                    .frame(minHeight: 58)
                    .samrahGlass()
                    .accessibilityLabel("اسمك في اللعبة، مطلوب")
                    .accessibilityHint("اكتب اسم أو لقب عشان تقدر تكمّل")

                Text("يكفي لقب. ينحفظ على جهازك وما ينرسل لنا.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                // MARK: - Character Selection

                Text("اختر شخصيتك")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 16))
                    : AnyLayout(HStackLayout(spacing: 16))

                layout {

                    ForEach(Player.Avatar.allCases, id: \.self) { avatar in

                        let chosen = avatar == model.draft.avatar

                        Button {

                            typing = false
                            model.draft.avatar = avatar

                        } label: {

                            VStack(spacing: 12) {

                                Pixel(avatar.rawValue)
                                    .frame(width: 82, height: 82)

                                Text(avatar.label)
                                    .font(.headline)
                                    .bold()
                            }
                            .padding(.vertical, 20)
                            .frame(maxWidth: .infinity)
                            .samrahGlass()
                            .overlay {

                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(
                                        chosen ? Color.gold : .clear,
                                        lineWidth: 2
                                    )
                            }
                            .overlay(alignment: .topLeading) {

                                if chosen {

                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.gold)
                                        .padding(10)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(avatar.label))
                        .accessibilityAddTraits(
                            chosen ? .isSelected : []
                        )
                    }
                }

                // MARK: - Delete Profile

                if editing {

                    Button("حذف بياناتي من الجهاز", role: .destructive) {
                        deleting = true
                    }
                    .buttonStyle(SamrahActionStyle())
                }

                Spacer(minLength: 0)

                // MARK: - Action Buttons

                VStack(spacing: 12) {

                    Button(editing ? "حفظ التغييرات" : "ادخل سمرة") {

                        typing = false
                        model.save()

                    }
                    .buttonStyle(
                        SamrahActionStyle(primary: true)
                    )
                    .disabled(model.draft.cleanName.isEmpty)
                    .accessibilityHint(
                        editing
                        ? "حفظ بياناتك الجديدة"
                        : "الانتقال إلى الصفحة الرئيسية"
                    )

                    Button("رجوع") {

                        typing = false

                        if editing {
                            model.sheet = nil
                        } else {
                            model.back()
                        }

                    }
                    .buttonStyle(SamrahActionStyle())
                    .accessibilityHint("العودة إلى الصفحة السابقة")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)

        // MARK: - Delete Confirmation

        .alert(
            "حذف الاسم والشخصية؟",
            isPresented: $deleting
        ) {

            Button("حذف", role: .destructive) {
                model.forgetPlayer()
            }

            Button("إلغاء", role: .cancel) {}
        }
    }
}

// MARK: - Preview

#Preview {
    ProfileView()
        .environmentObject(SamrahViewModel())
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .preferredColorScheme(.dark)
}

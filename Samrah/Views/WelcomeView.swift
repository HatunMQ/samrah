import SwiftUI

struct WelcomeView: View {

    let onStart: () -> Void

    var body: some View {

        PanelScreen {

            // MARK: - Character

            FahdHeader()
                .padding(.top, 60)

        } content: {

            VStack(spacing: 12) {

                // Scrolls only when the text gets too large to fit
                ScrollView {

                    VStack(spacing: 24) {

                        // MARK: - Welcome Title

                        Text("هلا والله!")
                            .font(.samrahTitle)
                            .frame(maxWidth: .infinity)
                            .accessibilityAddTraits(.isHeader)
                            .voiceOverStartsHere()
                            .padding(.top, 8)

                        // MARK: - Introduction

                        VStack(spacing: 18) {

                            Text(
                                "حيّاك في \(Text("سمرة").foregroundStyle(Color.samrahGoldButton).bold())، وما تحلى السَّمرة إلا بلمّة الأهل والأحباب؟"
                            )
                            .gatheredText()

                            Text(
                                "سمرة لعبة جمعات، نبي فيها نقرّبكم من بعض ونخلّي جمعتكم أحلى."
                            )
                            .gatheredText()
                        }
                        .font(.samrahBody)
                        .lineSpacing(8)
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)

                        // MARK: - Closing Question

                        Text("وش رايكم نبدأ سمرتنا؟")
                            .font(.samrahPlayerName)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)

                // MARK: - Start Button

                Button("يلا نبدأ", action: onStart)
                    .buttonStyle(.gold)
                    .accessibilityHint(
                        "الانتقال إلى صفحة تسجيل الاسم واختيار الشخصية"
                    )
            }
        }
    }
}

// MARK: - Preview

#Preview("Default") {

    WelcomeView(onStart: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {

    WelcomeView(onStart: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

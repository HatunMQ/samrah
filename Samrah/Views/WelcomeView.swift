import SwiftUI

struct WelcomeView: View {

    @EnvironmentObject private var model: SamrahViewModel

    @ScaledMetric(relativeTo: .title)
    private var titleSize: CGFloat = 30

    @ScaledMetric(relativeTo: .body)
    private var bodySize: CGFloat = 20

    @ScaledMetric(relativeTo: .headline)
    private var questionSize: CGFloat = 20

    var body: some View {

        SceneLayout(heightRatio: 0.45) {

            // MARK: - Character

            Pixel("Omar")
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .bottom
                )
                .padding(.top, 60)
                .accessibilityHidden(true)

        } content: {

            VStack(spacing: 0) {

                // MARK: - Welcome Title

                Text("هلا والله!")
                    .font(
                        .system(
                            size: titleSize,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .screenHeading()
                    .padding(.top, 8)

                Spacer(minLength: 24)

                // MARK: - Introduction

                VStack(
                    alignment: .leading,
                    spacing: 18
                ) {

                    Text(
                        "حيّاك في \(Text("سمرة").foregroundColor(.gold).bold())، ووش تحلى السَّمرة إلا بلمّة الأهل والأحباب؟"
                    )
                    .font(
                        .system(
                            size: bodySize,
                            weight: .medium
                        )
                    )

                    Text(
                        "سمرة لعبة جمعات، نبي فيها نقرّبكم من بعض ونخلّي جمعتكم أحلى."
                    )
                    .font(
                        .system(
                            size: bodySize,
                            weight: .regular
                        )
                    )
                }
                .foregroundStyle(.white.opacity(0.94))
                .multilineTextAlignment(.leading)
                .lineSpacing(8)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .padding(.horizontal, 14)
                .accessibilityElement(children: .combine)

                // MARK: - Closing Question

                Text("وش رايكم نبدأ سمرتنا؟")
                    .font(
                        .system(
                            size: questionSize,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 26)

                Spacer(minLength: 30)

                // MARK: - Start Button

                Button {

                    model.advance()

                } label: {

                    Text("يلا نبدأ")
                }
                .buttonStyle(
                    SamrahActionStyle(primary: true)
                )
                .accessibilityHint(
                    "الانتقال إلى صفحة تسجيل الاسم واختيار الشخصية"
                )
            }
        }
    }
}

// MARK: - Preview

#Preview {

    WelcomeView()
        .environmentObject(SamrahViewModel())
        .environment(\.layoutDirection, .rightToLeft)
        .environment(
            \.locale,
            Locale(identifier: "ar_SA")
        )
        .preferredColorScheme(.dark)
}

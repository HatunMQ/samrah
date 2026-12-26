import SwiftUI

struct WelcomeView: View {

    @EnvironmentObject private var model: SamrahViewModel

    var body: some View {

        SceneLayout(heightRatio: 0.48) {

            // MARK: - Character

            Pixel("Omar")
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .bottom
                )
                .padding(.top, 64)
                .accessibilityHidden(true)

        } content: {

            VStack(spacing: 18) {

                // MARK: - Welcome Title

                Text("هلا والله!")
                    .font(.title.bold())
                    .screenHeading()

                Spacer(minLength: 0)

                // MARK: - Welcome Description

                Text("حيّاك في سمرة")
                    .font(.headline)

                Text(
                    "وش تحلى السَّمرة إلا بلمّة الأهل والأحباب؟"
                )

                Text("سمرة")
                    .font(.headline.bold())

                Text(
                    "لعبة جمعات نبي فيها نقرّبكم من بعض ونخلّي جمعتكم أحلى"
                )

                Text("وش رايكم نبدأ سمرتنا؟")

                Spacer(minLength: 0)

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
            .multilineTextAlignment(.center)
            .lineSpacing(5)
        }
    }
}

// MARK: - Preview

#Preview {

    WelcomeView()
        .environmentObject(SamrahViewModel())
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

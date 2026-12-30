import SwiftUI

// First lobby screen: create a session or join one
struct SessionStartView: View {
    let onCreate: () -> Void
    let onJoin: () -> Void
    let onBack: () -> Void

    var body: some View {
        PanelScreen {
            // Fills the screen width on any device
            Image(decorative: "header_city")
                .resizable()
                .scaledToFit()
                // Tucks the bottom of the city behind the panel
                .padding(.bottom, -27)
        } content: {
            VStack(spacing: 12) {
                // Scrolls only when the text gets too large to fit
                ScrollView {
                    Text("سوّ جلسة أو ادخل جلسة")
                        .font(.samrahTitle)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                        .voiceOverStartsHere()
                }
                .defaultScrollAnchor(.center, for: .alignment)
                .scrollBounceBehavior(.basedOnSize)

                Button("سوّ جلسة", action: onCreate)
                    .buttonStyle(.gold)
                    .accessibilityHint("تسوي جلسة جديدة وتعطي ربعك الكود")

                Button("ادخل جلسة", action: onJoin)
                    .buttonStyle(.purple)
                    .accessibilityHint("تكتب الكود اللي وصلك من صاحب الجلسة")

                Button("رجوع", action: onBack)
                    .buttonStyle(.purple)
                    .accessibilityHint("يرجعك للصفحة الرئيسية")
                    .padding(.top, 24)
            }
        }
    }
}


#Preview {
    SessionStartView(onCreate: { }, onJoin: { }, onBack: { })
        .environment(\.layoutDirection, .rightToLeft)
}

#Preview("Large Text") {
    SessionStartView(onCreate: { }, onJoin: { }, onBack: { })
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}

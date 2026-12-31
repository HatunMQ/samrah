import SwiftUI

// First lobby screen: create a session or join one
struct SessionStartView: View {
    let onCreate: () -> Void
    let onJoin: () -> Void
    let onBack: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        PanelScreen {
            ZStack(alignment: .topLeading) {
                // Fills the screen width on any device
                Image(decorative: "header_city")
                    .resizable()
                    .scaledToFit()
                    // Tucks the bottom of the city behind the panel
                    .padding(.bottom, -27)
                    // More sky makes the panel shorter.
                    // Very large text needs that space, so the panel stays tall.
                    .padding(.top, typeSize.isAccessibilitySize ? 0 : 90)

                BackButton(hint: "يرجعك للصفحة الرئيسية", action: onBack)
                    .padding(.horizontal, 24)
            }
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
            }
        }
        // VoiceOver: the two-finger scrub gesture goes back too
        .accessibilityAction(.escape, onBack)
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

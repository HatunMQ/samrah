import SwiftUI

struct HomeView: View {

    @EnvironmentObject private var model: SamrahViewModel

    @Environment(\.dynamicTypeSize)
    private var typeSize

    // MARK: - Future Navigation

    var onHowToPlay: (() -> Void)? = nil

    var onStartGame: (() -> Void)? = nil

    var body: some View {

        SceneLayout(heightRatio: 0.47) {

            VStack(spacing: 18) {

                // MARK: - Header

                HStack {

                    // Player Information

                    HStack(spacing: 10) {

                        Pixel(model.player.avatar.rawValue)
                            .frame(width: 42, height: 42)
                            .clipShape(Circle())
                            .overlay {
                                Circle()
                                    .stroke(
                                        Color.gold,
                                        lineWidth: 2
                                    )
                            }

                        Text(
                            "هلا، \(model.player.name)"
                        )
                        .font(.headline)
                        .lineLimit(2)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .samrahGlass()
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        "هلا، \(model.player.name)"
                    )
                    .screenHeading()

                    Spacer()

                    // Settings Button

                    Button {

                        model.openSettings()

                    } label: {

                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 21))
                    }
                    .buttonStyle(
                        SamrahActionStyle(compact: true)
                    )
                    .accessibilityLabel("الإعدادات")
                    .accessibilityHint(
                        "فتح إعدادات سمرة"
                    )
                }
                .padding(.horizontal, 22)

                // MARK: - Omar Character

                Pixel("Omar")
                    .frame(
                        maxHeight: .infinity,
                        alignment: .bottom
                    )
                    .accessibilityHidden(true)
            }

        } content: {

            VStack(spacing: 24) {

                Spacer(minLength: 0)

                // MARK: - Game Card

                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 16))
                    : AnyLayout(HStackLayout(spacing: 12))

                layout {

                    Pixel("Door")
                        .frame(maxWidth: 155)
                        .accessibilityHidden(true)

                    VStack(spacing: 18) {

                        Text("أهل الحارة")
                            .font(.title3.bold())
                            .accessibilityAddTraits(.isHeader)

                        Button {

                            onHowToPlay?()

                        } label: {

                            Text("كيف نلعب؟")
                        }
                        .buttonStyle(
                            SamrahActionStyle(
                                primary: true,
                                compact: true
                            )
                        )
                        .disabled(onHowToPlay == nil)
                        .accessibilityLabel(
                            "كيف نلعب أهل الحارة؟"
                        )
                    }
                    .padding(.vertical, 18)
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .samrahGlass()

                Spacer(minLength: 0)

                // MARK: - Start Game

                Button {

                    onStartGame?()

                } label: {

                    Text("يلا نبدأ")
                }
                .buttonStyle(
                    SamrahActionStyle(primary: true)
                )
                .disabled(onStartGame == nil)
                .accessibilityLabel("يلا نبدأ")

                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Preview

#Preview {

    HomeView()
        .environmentObject(SamrahViewModel())
        .environment(\.layoutDirection, .rightToLeft)
        .environment(
            \.locale,
            Locale(identifier: "ar_SA")
        )
        .preferredColorScheme(.dark)
}

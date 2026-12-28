//
//  StoryIntroView.swift
//  Samrah
//
//  شاشة سرد القصة: "يا أهل الحارة"
//

import SwiftUI

struct StoryIntroView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        PanelScreen {
            // السماء والحارة والشخصية
            ZStack(alignment: .bottom) {
                Image("header_city")
                    .resizable()
                    .scaledToFit()
                    // Tucks the bottom of the city behind the panel
                    .padding(.bottom, -27)
                Image("story_character")
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(maxHeight: 247)
            }
            .accessibilityHidden(true)
        } content: {
            // الكرت
            VStack(spacing: 12) {
                // Scrolls only when the text gets too large to fit
                ScrollView {
                    VStack(spacing: 20) {
                        ScreenTitle(text: "يا أهل الحارة")
                        ScreenBody(text: "كانت حارتنا تعيش بأمان، وفي ليلة هادية دخلت عصابة واندسّت بين أهلها")
                        ScreenBody(text: "من يومها صار الشك بين الجيران... مين يخفي سرّه؟")
                        ScreenBody(text: "دوركم تحمون أهل الحارة وتكشفون العصابة")
                    }
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                // Leaving early would cut the story for the whole room
                GameButton(title: store.isNarratorPlaying ? "انتظر فهد يخلص" : "ندخل الحارة",
                           isEnabled: !store.isNarratorPlaying) {
                    store.enterNeighborhood()
                }
            }
        }
    }
}

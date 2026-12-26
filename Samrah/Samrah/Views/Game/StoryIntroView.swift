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
        ZStack {
            SamrahTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                // السماء والحارة والشخصية
                ZStack(alignment: .bottom) {
                    Image("night_skyline")
                        .resizable()
                        .interpolation(.none)
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 240)
                        .clipped()
                    Image("story_character")
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(height: 190)
                }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
                .padding(.top, 20)

                // الكرت
                VStack(spacing: 14) {
                    ScreenTitle(text: "يا أهل الحارة")
                    ScreenBody(text: "كانت حارتنا تعيش بأمان، وفي ليلة هادية دخلت عصابة واندسّت بين أهلها")
                    ScreenBody(text: "من يومها صار الشك بين الجيران... مين يخفي سرّه؟")
                    ScreenBody(text: "دوركم تحمون أهل الحارة وتكشفون العصابة")
                    Spacer(minLength: 12)
                    GameButton(title: "ندخل الحارة") { store.enterNeighborhood() }
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                        .fill(SamrahTheme.panel)
                        .ignoresSafeArea(edges: .bottom)
                )
            }
        }
    }
}

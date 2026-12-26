//
//  NightViews.swift
//  Samrah
//
//  شاشات الليل: حلّ الليل، وجاء دور العصابة.
//

import SwiftUI

/// "حلّ الليل"
struct NightStartView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            round: store.round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: "حلّ الليل")
            Spacer().frame(height: 24)
            ScreenBody(text: "غمّضوا مع صوتي وخلّوا جوالاتكم قريبة، إذا وصلك تنبيه خاص اتبع تعليماته")
        } buttons: {
            GameButton(title: "إعادة النداء") { store.replayNarration() }
        }
    }
}

/// "جاء دور العصابة": يشوفها كل اللاعبين
struct GangWakeView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            round: store.round,
            onLeave: onLeave
        ) {
            ScreenTitle(text: "جاء دور العصابة")
            Spacer().frame(height: 24)
            ScreenBody(text: "انتظروا إشارة فهد، التعليمات توصل لصاحب الدور على جواله بس")
        } buttons: {
            GameButton(title: "إعادة النداء") { store.replayNarration() }
        }
    }
}


/// "ننتظر الباقين": بعد ما يفهم اللاعب دوره
struct RoleWaitingView: View {
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            onLeave: onLeave
        ) {
            ScreenTitle(text: "ننتظر الباقين")
            Spacer().frame(height: 24)
            ScreenBody(text: "يبدأ الليل أول ما الكل يفهم دوره")
        } buttons: {
            EmptyView()
        }
    }
}

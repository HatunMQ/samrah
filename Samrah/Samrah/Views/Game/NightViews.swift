//
//  NightViews.swift
//  Samrah
//
//  شاشات الليل: جاء الليل، وننتظر الباقين، ونام يا فلان.
//

import SwiftUI

/// "جاء الليل"
struct NightStartView: View {
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            onLeave: onLeave
        ) {
            ScreenTitle(text: "جاء الليل")
            Spacer().frame(height: 24)
            ScreenBody(text: "ناموا يا أهل الحارة، وخلّوا جوالاتكم قريبة")
            ScreenBody(text: "غمّضوا عيونكم ولا تفتحونها إلا إذا جاء دوركم")
        } buttons: {
            EmptyView()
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

/// "نام يا حارس": تطلع للكل بنفس اللحظة، فما ينعرف مين كان صاحب الدور
struct AsleepView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    private var title: String {
        switch store.sleepingRole {
        case .gang:     return "نامي يا عصابة"
        case .guardian: return "نام يا حارس الحارة"
        case .tracker:  return "نام يا قصّاص الأثر"
        case .citizen:  return "ناموا يا أهل الحارة"
        }
    }

    var body: some View {
        GamePanelScreen(
            artName: "night_moon",
            fallbackSymbol: "moon.stars.fill",
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            Spacer().frame(height: 24)
            ScreenBody(text: "الكل نايم الحين")
        } buttons: {
            EmptyView()
        }
    }
}

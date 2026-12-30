//
//  RoleRevealView.swift
//  Samrah
//
//  كشف الدور: شاشة وحدة تتغير حسب الدور (عصابة، حارس، قصّاص، أهل الحارة).
//

import SwiftUI

struct RoleRevealView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        let info = RoleInfo(role: store.myRole, partners: store.gangPartners)
        CardScreen(
            artName: info.artName,
            fallbackSymbol: info.fallbackSymbol,
            artTouchesCard: store.myRole == .citizen,
            buttonTitle: "فهمت دوري",
            onButton: { store.roleUnderstood() },
            onLeave: onLeave
        ) {
            ScreenTitle(text: info.title)
            ForEach(info.lines, id: \.self) { ScreenBody(text: $0) }
        }
        .accessibilityElement(children: .contain)
    }
}

/// النصوص والرسمة لكل دور
struct RoleInfo {
    let title: String
    let lines: [String]
    let artName: String
    let fallbackSymbol: String

    init(role: Role, partners: [Player]) {
        switch role {
        case .gang:
            title = "أنت من العصابة"
            if partners.isEmpty {
                // Small games have only one gang member
                lines = ["اختار لاعب كل ليلة", "أنت لحالك في العصابة"]
            } else {
                let names = partners.map(\.name).joined(separator: " و")
                lines = ["اتفق مع ربعك على لاعب كل ليلة", "ربعك \(names)"]
            }
            artName = "role_gang_mask"
            fallbackSymbol = "theatermasks.fill"
        case .guardian:
            title = "أنت حارس الحارة"
            lines = ["كل ليلة تحمي واحد، وتقدر تحمي نفسك",
                     "ما تقدر تحمي نفس الشخص ليلتين ورا بعض"]
            artName = "role_guard_shield"
            fallbackSymbol = "shield.lefthalf.filled"
        case .tracker:
            title = "أنت قصّاص الأثر"
            lines = ["كل ليلة تفحص لاعب، وتعرف هو من العصابة أو من أهل الحارة"]
            artName = "role_tracker_lens"
            fallbackSymbol = "magnifyingglass"
        case .citizen:
            title = "أنت من أهل الحارة"
            lines = ["اسمع النقاش، اربط بين الكلام، وصوّت"]
            artName = "role_house"
            fallbackSymbol = "house.fill"
        }
    }
}

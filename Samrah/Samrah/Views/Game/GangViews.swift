//
//  GangViews.swift
//  Samrah
//
//  شاشات العصابة: مين تختارون؟ ← بانتظار الاتفاق ← اتفقتوا / انتهى الوقت
//

import SwiftUI

// MARK: - مين تختارون؟

struct GangChooseView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let onLeave: () -> Void

    // Two columns, or one when the user's text size is very large
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12),
              count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        GamePanelScreen(
            artName: "role_gang_mask",
            fallbackSymbol: "theatermasks.fill",
            timer: (store.timerText, store.secondsLeft),
            onLeave: onLeave
        ) {
            ScreenTitle(text: store.isSoloGang ? "مين تختار؟" : "مين تختارون؟")
            ScreenBody(text: store.isSoloGang
                       ? "اختار لاعب يطلع من اللعبة الليلة، عندك \(store.chooseDuration.arabicDigits) ثانية"
                       : "اتفقوا على لاعب يطلع من اللعبة الليلة، عندكم \(store.chooseDuration.arabicDigits) ثانية")
            if !store.isSoloGang {
                ScreenBody(text: "ربعك: \(store.partnerNames)")
            }
            // تنزل لو كثروا اللاعبين
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(store.gangTargets) { player in
                    PlayerTile(
                        player: player,
                        isSelected: store.myChoice == player,
                        chosenBy: store.partnersWhoChose(player).map(\.name)
                    ) {
                        store.select(player)
                    }
                }
            }
            .padding(.top, 4)
        } buttons: {
            GameButton(title: "تأكيد الاختيار", isEnabled: store.myChoice != nil) {
                store.confirmChoice()
            }
        }
    }
}

/// خانة اسم اللاعب
struct PlayerTile: View {
    let player: Player
    let isSelected: Bool
    /// أسماء ربعي اللي اختاروا هاللاعب
    let chosenBy: [String]
    /// A short line under the name, like "أنت"
    var note: String? = nil
    let action: () -> Void

    private var isPartnerChoice: Bool { !chosenBy.isEmpty }

    private var goldGradient: LinearGradient {
        LinearGradient(colors: [.samrahGoldButton, .samrahGoldButtonDark],
                       startPoint: .top,
                       endPoint: .bottom)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.samrahSmallButton)
                    }
                    Text(player.name)
                        .font(.samrahPlayerName)
                }
                if let note {
                    Text(note)
                        .font(.samrahCaption)
                }
                if isPartnerChoice {
                    Text(chosenBy.joined(separator: "، "))
                        .font(.samrahCaption)
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 64)
            .foregroundStyle(isSelected ? Color.samrahButtonText : Color.samrahText)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? AnyShapeStyle(goldGradient) : AnyShapeStyle(Color.samrahField))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(isPartnerChoice && !isSelected ? Color.samrahGoldButton : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(player.name)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var accessibilityValue: String {
        var parts: [String] = []
        if isSelected { parts.append("اختيارك") }
        if isPartnerChoice { parts.append("اختاره \(chosenBy.joined(separator: " و"))") }
        if let note { parts.append(note) }
        return parts.joined(separator: "، ")
    }
}

// MARK: - بانتظار الاتفاق

struct GangWaitingView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        GamePanelScreen(
            artName: "role_gang_mask",
            fallbackSymbol: "theatermasks.fill",
            timer: (store.timerText, store.secondsLeft),
            onLeave: onLeave
        ) {
            ScreenTitle(text: "بانتظار الاتفاق")
            Spacer().frame(height: 24)
            ScreenBody(text: store.waitingText)
            ScreenBody(text: "اتفقوا على اسم واحد قبل ما يخلص الوقت")
        } buttons: {
            GameButton(title: "غيّر اختيارك") { store.changeChoice() }
        }
    }
}

// MARK: - اتفقتوا

struct GangAgreedView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        ResultCardScreen(
            title: store.isSoloGang ? "تم الاختيار" : "اتفقتوا",
            message: "\(store.isSoloGang ? "اختيارك" : "اختياركم"): \(store.agreedTarget?.name ?? "")",
            buttonTitle: "إخفاء الاختيار",
            onButton: { store.hideChoice() },
            onLeave: onLeave
        )
    }
}

// MARK: - انتهى الوقت

struct GangTimeUpView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        ResultCardScreen(
            title: "انتهى الوقت",
            message: store.isSoloGang
                ? "ما اخترت أحد، فما أحد يطلع الليلة"
                : "ما اتفقتوا على أحد، فما أحد يطلع الليلة",
            buttonTitle: "متابعة",
            onButton: { store.continueAfterTimeUp() },
            onLeave: onLeave
        )
    }
}

/// كرت النتيجة (اتفقتوا / انتهى الوقت) مع قناع العصابة
struct ResultCardScreen: View {
    let title: String
    let message: String
    let buttonTitle: String
    let onButton: () -> Void
    let onLeave: () -> Void

    var body: some View {
        CardScreen(
            artName: "role_gang_mask",
            fallbackSymbol: "theatermasks.fill",
            buttonTitle: buttonTitle,
            onButton: onButton,
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            ScreenBody(text: message)
        }
    }
}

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
    let onLeave: () -> Void

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        PanelScreen(
            artName: "",
            fallbackSymbol: "",
            artSize: 0,
            timer: (store.timerText, store.secondsLeft),
            onLeave: onLeave
        ) {
            ScreenTitle(text: store.isSoloGang ? "مين تختار؟" : "مين تختارون؟")
            ScreenBody(text: store.isSoloGang
                       ? "اختار لاعب واحد خلال \(store.chooseDuration.arabicDigits) ثانية"
                       : "اتفقوا على لاعب واحد خلال \(store.chooseDuration.arabicDigits) ثانية")
            // تنزل لو كثروا اللاعبين
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(store.choosablePlayers) { player in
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
            }
            .scrollIndicators(.hidden)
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
    let action: () -> Void

    private var isPartnerChoice: Bool { !chosenBy.isEmpty }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                    }
                    Text(player.name)
                        .font(.system(size: 14, weight: .semibold))
                }
                if isPartnerChoice {
                    Text(chosenBy.joined(separator: "، "))
                        .font(.system(size: 10))
                        .opacity(0.8)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .foregroundStyle(isSelected ? SamrahTheme.onGold : SamrahTheme.textPrimary)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? AnyShapeStyle(SamrahTheme.goldGradient) : AnyShapeStyle(SamrahTheme.tile))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isPartnerChoice && !isSelected ? SamrahTheme.goldTop : .clear, lineWidth: 1.5)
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
        return parts.joined(separator: "، ")
    }
}

// MARK: - بانتظار الاتفاق

struct GangWaitingView: View {
    @Environment(GameStore.self) private var store
    let onLeave: () -> Void

    var body: some View {
        PanelScreen(
            artName: "",
            fallbackSymbol: "",
            artSize: 0,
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
            message: "ما صار اتفاق هالليلة",
            buttonTitle: "متابعة",
            onButton: { store.continueAfterTimeUp() },
            onLeave: onLeave
        )
    }
}

/// كرت النتيجة (اتفقتوا / انتهى الوقت) مع رسمة البيت
struct ResultCardScreen: View {
    let title: String
    let message: String
    let buttonTitle: String
    let onButton: () -> Void
    let onLeave: () -> Void

    var body: some View {
        CardScreen(
            artName: "role_house",
            fallbackSymbol: "house.fill",
            buttonTitle: buttonTitle,
            onButton: onButton,
            onLeave: onLeave
        ) {
            ScreenTitle(text: title)
            ScreenBody(text: message)
        }
    }
}

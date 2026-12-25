//
//  GameScreenParts.swift
//  Samrah
//
//  قطع تتكرر في كل شاشات اللعبة: زر المغادرة، رقم الجولة، العداد، الرسمة، والكرت.
//

import SwiftUI
import UIKit

// MARK: - زر المغادرة (فوق يسار)

struct LeaveButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("مغادرة")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(SamrahTheme.textPrimary)
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background(SamrahTheme.secondary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(SamrahTheme.secondaryBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("مغادرة الجلسة")
    }
}

// MARK: - العداد 00:30

struct TimerBadge: View {
    let text: String
    let secondsLeft: Int

    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .bold).monospacedDigit())
            .foregroundStyle(SamrahTheme.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(SamrahTheme.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(SamrahTheme.secondaryBorder, lineWidth: 1))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("باقي \(secondsLeft) ثانية")
    }
}

// MARK: - الرسمة (بكسل آرت)
// لو الصورة مو موجودة في Assets، تطلع أيقونة مؤقتة بدالها.

struct ArtImage: View {
    let name: String
    let fallbackSymbol: String
    var size: CGFloat = 70

    var body: some View {
        Group {
            if UIImage(named: name) != nil {
                Image(name)
                    .resizable()
                    .interpolation(.none)   // عشان البكسل آرت يطلع حاد
                    .scaledToFit()
            } else {
                Image(systemName: fallbackSymbol)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(SamrahTheme.goldGradient)
                    .padding(size * 0.15)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true) // رسمة للزينة، VoiceOver يتجاهلها
    }
}

// MARK: - الشريط اللي فوق (مغادرة + الجولة / العداد)

struct GameTopBar: View {
    var round: Int? = nil
    var timer: (text: String, seconds: Int)? = nil
    let onLeave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                LeaveButton(action: onLeave)
                Spacer()
                if let round {
                    Text("الجولة \(round.arabicDigits)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(SamrahTheme.textPrimary)
                }
            }
            if let timer {
                TimerBadge(text: timer.text, secondsLeft: timer.seconds)
            }
        }
        .environment(\.layoutDirection, .leftToRight) // المغادرة يسار والجولة يمين زي التصميم
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

// MARK: - شاشة بكرت تحت (أغلب شاشات الليل)

struct PanelScreen<Content: View, Buttons: View>: View {
    let artName: String
    let fallbackSymbol: String
    var artSize: CGFloat = 70
    var round: Int? = nil
    var timer: (text: String, seconds: Int)? = nil
    let onLeave: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        ZStack {
            SamrahTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                GameTopBar(round: round, timer: timer, onLeave: onLeave)
                if !artName.isEmpty && artSize > 0 {
                    ArtImage(name: artName, fallbackSymbol: fallbackSymbol, size: artSize)
                        .padding(.vertical, 20)
                } else {
                    Spacer().frame(height: 40)
                }
                VStack(spacing: 16) {
                    content()
                    Spacer(minLength: 12)
                    VStack(spacing: 10) { buttons() }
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

// MARK: - شاشة بكرت في النص (شاشات كشف الدور)

struct CardScreen<Content: View>: View {
    let artName: String
    let fallbackSymbol: String
    let buttonTitle: String
    let onButton: () -> Void
    let onLeave: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            SamrahTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                GameTopBar(onLeave: onLeave)
                ArtImage(name: artName, fallbackSymbol: fallbackSymbol)
                    .padding(.vertical, 20)
                VStack(spacing: 16) {
                    content()
                    GameButton(title: buttonTitle, action: onButton)
                        .padding(.top, 8)
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 24).fill(SamrahTheme.panel))
                .padding(.horizontal, 16)
                Spacer()
            }
        }
    }
}

// MARK: - العنوان والنص

struct ScreenTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(SamrahTheme.textPrimary)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }
}

struct ScreenBody: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(SamrahTheme.textSecondary)
            .multilineTextAlignment(.center)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - أرقام عربية

extension Int {
    var arabicDigits: String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "ar")
        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}

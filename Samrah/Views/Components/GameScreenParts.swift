//
//  GameScreenParts.swift
//  Samrah
//
//  قطع تتكرر في كل شاشات اللعبة: العداد، الرسمة، والكرت.
//  زر المغادرة موجود في LeaveButton.swift
//

import SwiftUI
import UIKit

// MARK: - العداد 00:30

struct TimerBadge: View {
    let text: String
    let secondsLeft: Int

    var body: some View {
        Text(text)
            .font(.samrahButton.monospacedDigit())
            .foregroundStyle(Color.samrahText)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .glassEffect(.regular.tint(.samrahPurpleButton), in: .rect(cornerRadius: 19))
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel("الوقت الباقي")
            .accessibilityValue(remainingText)
    }

    private var remainingText: String {
        let minutes = secondsLeft / 60
        let seconds = secondsLeft % 60
        if minutes > 0 && seconds > 0 { return "\(minutes.arabicDigits) دقيقة و\(seconds.arabicDigits) ثانية" }
        if minutes > 0 { return "\(minutes.arabicDigits) دقيقة" }
        return "\(seconds.arabicDigits) ثانية"
    }
}

// MARK: - الرسمة (بكسل آرت)
// لو الصورة مو موجودة في Assets، تطلع أيقونة مؤقتة بدالها.

struct ArtImage: View {
    let name: String
    let fallbackSymbol: String
    var size: CGFloat = 100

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
                    .foregroundStyle(Color.samrahGoldButton)
                    .padding(size * 0.15)
            }
        }
        .frame(width: size, height: size * 0.87, alignment: .bottom)
        .accessibilityHidden(true) // رسمة للزينة، VoiceOver يتجاهلها
    }
}

// MARK: - الشريط اللي فوق (مغادرة + العداد)

struct GameTopBar: View {
    @Environment(GameStore.self) private var store
    var timer: (text: String, seconds: Int)? = nil
    let onLeave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                // The phone is at the ear, so a touch by mistake can't leave the game.
                // Its space stays, so nothing on the screen moves.
                if store.isHearingSecret {
                    LeaveButton(action: onLeave).hidden()
                } else {
                    LeaveButton(action: onLeave)
                }
                Spacer()
            }
            if let timer {
                TimerBadge(text: timer.text, secondsLeft: timer.seconds)
            }
        }
        .environment(\.layoutDirection, .leftToRight) // المغادرة يسار زي التصميم
        .padding(.horizontal, 26)
        .padding(.vertical, 16)
    }
}

// MARK: - شاشة بكرت تحت (أغلب شاشات الليل)

struct GamePanelScreen<Content: View, Buttons: View>: View {
    let artName: String
    let fallbackSymbol: String
    var artSize: CGFloat = 100
    var timer: (text: String, seconds: Int)? = nil
    let onLeave: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        PanelScreen {
            ZStack(alignment: .top) {
                // Hidden with very large text to leave room for the button
                if !artName.isEmpty && !typeSize.isAccessibilitySize {
                    ArtImage(name: artName, fallbackSymbol: fallbackSymbol, size: artSize)
                        .padding(.top, 45)
                        .padding(.bottom, 30)
                }
                GameTopBar(timer: timer, onLeave: onLeave)
            }
            .frame(minHeight: 162, alignment: .top)
        } content: {
            VStack(spacing: 12) {
                // Scrolls only when the text gets too large to fit
                ScrollView {
                    VStack(spacing: 16) {
                        content()
                    }
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                buttons()
            }
        }
    }
}

// MARK: - شاشة بكرت في النص (شاشات كشف الدور)

struct CardScreen<Content: View>: View {
    let artName: String
    let fallbackSymbol: String
    // The house sits directly on the card
    var artTouchesCard = false
    // Without a title there is no button, and the game moves on by itself
    var buttonTitle: String? = nil
    var isButtonEnabled = true
    var onButton: () -> Void = {}
    let onLeave: () -> Void
    @ViewBuilder let content: () -> Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                // Hidden with very large text to leave room for the button
                if !typeSize.isAccessibilitySize {
                    ArtImage(name: artName,
                             fallbackSymbol: fallbackSymbol,
                             size: artTouchesCard ? 119 : 100)
                        .padding(.top, artTouchesCard ? 92 : 54)
                        .padding(.bottom, artTouchesCard ? 0 : 54)
                }
                GameTopBar(onLeave: onLeave)
            }

            // Scrolls only when the text gets too large to fit
            ScrollView {
                VStack(spacing: 24) {
                    content()
                    if let buttonTitle {
                        GameButton(title: buttonTitle, isEnabled: isButtonEnabled, action: onButton)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 25)
                .padding(.vertical, 32)
                .frame(maxWidth: .infinity)
                .background(Color.samrahPanel, in: .rect(cornerRadius: 40))
                .padding(.horizontal, 11)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background {
            Color.samrahBackground.ignoresSafeArea()
        }
    }
}

// MARK: - العنوان والنص

struct ScreenTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.samrahTitle)
            .foregroundStyle(Color.samrahText)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
            // أول ما تفتح الشاشة، VoiceOver يبدأ من العنوان
            .voiceOverStartsHere()
    }
}

struct ScreenBody: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.samrahBody)
            .foregroundStyle(Color.samrahSecondaryText)
            .lineSpacing(4)
            .gatheredText()
    }
}

// MARK: - الكلام الملموم

/// Gathers text in the middle over shorter lines
private struct GatheredText: ViewModifier {
    // Grows with the user's text size, so very large text uses the full width
    @ScaledMetric(relativeTo: .subheadline) private var maxWidth: CGFloat = 250

    func body(content: Content) -> some View {
        content
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: maxWidth)
    }
}

extension View {
    /// للوصف والسطور اللي تحت العنوان، مو للعناوين
    func gatheredText() -> some View {
        modifier(GatheredText())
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

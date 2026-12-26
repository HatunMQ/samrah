import SwiftUI

struct SamrahActionStyle: ButtonStyle {

    var primary: Bool = false
    var compact: Bool = false

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency

    private let gold = Color(
        red: 1,
        green: 0.78,
        blue: 0.32
    )

    private let navy = Color(
        red: 0.07,
        green: 0.06,
        blue: 0.16
    )

    private let shape = RoundedRectangle(
        cornerRadius: 18,
        style: .continuous
    )

    func makeBody(configuration: Configuration) -> some View {

        let label = configuration.label
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(primary ? navy : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(
                minWidth: 46,
                maxWidth: compact ? nil : .infinity,
                minHeight: compact ? 46 : 58
            )
            .contentShape(shape)

        return glassBackground(label)
            .opacity(isEnabled ? 1 : 0.6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(
                .easeInOut(duration: 0.15),
                value: configuration.isPressed
            )
    }

    @ViewBuilder
    private func glassBackground<V: View>(
        _ label: V
    ) -> some View {

        if reduceTransparency {

            label
                .background(primary ? gold : Color.tile, in: shape)
                .overlay(
                    shape.stroke(.white.opacity(0.4))
                )

        } else {

            #if compiler(>=6.2)

            if #available(iOS 26.0, *) {

                if primary {
                    label
                        .glassEffect(
                            .regular
                                .tint(gold.opacity(0.85))
                                .interactive(),
                            in: shape
                        )
                } else {
                    label
                        .glassEffect(
                            .regular.interactive(),
                            in: shape
                        )
                }

            } else {
                fallbackGlass(label)
            }

            #else

            fallbackGlass(label)

            #endif
        }
    }

    private func fallbackGlass<V: View>(
        _ label: V
    ) -> some View {

        label
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay {
                        shape.fill(
                            primary
                            ? gold.opacity(0.8)
                            : Color.white.opacity(0.08)
                        )
                    }
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.28),
                                    .clear,
                                    .white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                    .overlay {
                        shape.strokeBorder(
                            .white.opacity(0.35),
                            lineWidth: 1
                        )
                    }
            }
    }
}//
//  SamrahActionStyle.swift
//  Samrah
//
//  Created by Hatun on 17/07/1448 AH.
//


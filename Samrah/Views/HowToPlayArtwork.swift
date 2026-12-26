import SwiftUI

struct HowToPlayArtwork: View {

    let step: HowToPlayStep

    var body: some View {

        ZStack(alignment: .bottom) {

            switch step {

            case .introduction:

                Pixel("Door")
                    .frame(width: 130, height: 130)

            case .roles:

                Skyline()

            case .round:

                GuidePixelIcon(
                    pattern: moonPattern
                )
                .frame(width: 100, height: 100)
                .padding(.bottom, 24)

            case .winning:

                GuidePixelIcon(
                    pattern: trophyPattern
                )
                .frame(width: 105, height: 90)

            case .privacy, .privacyTest:

                GuidePixelIcon(
                    pattern: phonePattern
                )
                .frame(width: 110, height: 100)
                .padding(.bottom, 22)
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .bottom
        )
        .accessibilityHidden(true)
    }

    // MARK: - Moon

    private var moonPattern: [String] {

        [
            "....GGG.........",
            "...GGG..........",
            "..GGG...........",
            ".GGG........G...",
            ".GGG.......GGG..",
            "GGGG........G...",
            "GGGG............",
            "GGGG............",
            ".GGGG...........",
            ".GGGGG.......GG.",
            "..GGGGGG...GGG..",
            "...GGGGGGGGGG...",
            "....GGGGGGGG....",
            "......GGGG......"
        ]
    }

    // MARK: - Trophy

    private var trophyPattern: [String] {

        [
            "....GGGGGGGG....",
            ".GGGGYYYYYYGGGG.",
            ".G.GGYYYYYYGG.G.",
            ".G.GGYYYYYYGG.G.",
            ".GGGGYYYYYYGGGG.",
            "..GGGGYYYYGGGG..",
            "....GGGGGGGG....",
            ".....GGGGGG.....",
            ".......GG.......",
            ".......GG.......",
            "......GGGG......",
            ".....PPPPPP.....",
            "....PPPPPPPP...."
        ]
    }

    // MARK: - Phone

    private var phonePattern: [String] {

        [
            ".....PPPPPP.....",
            ".....PWWWWP.....",
            ".....PWWWWP.....",
            "..T..PWWWWP..T..",
            "..T.TPWGGWPT.T..",
            "..T.TPWGGWPT.T..",
            "..T.TPWGGWPT.T..",
            "..T..PWWWWP..T..",
            ".....PWWWWP.....",
            ".....PWGGWP.....",
            ".....PPPPPP....."
        ]
    }
}

// MARK: - Pixel Renderer

private struct GuidePixelIcon: View {

    let pattern: [String]

    var body: some View {

        Canvas { context, size in

            let columns = pattern
                .map(\.count)
                .max() ?? 1

            let rows = pattern.count

            let pixelSize = floor(
                min(
                    size.width / CGFloat(columns),
                    size.height / CGFloat(rows)
                )
            )

            let offsetX = (
                size.width -
                CGFloat(columns) * pixelSize
            ) / 2

            let offsetY = (
                size.height -
                CGFloat(rows) * pixelSize
            ) / 2

            for (row, line) in pattern.enumerated() {

                for (column, character) in line.enumerated() {

                    guard let color = pixelColor(character) else {
                        continue
                    }

                    let rectangle = CGRect(

                        x: offsetX + CGFloat(column) * pixelSize,

                        y: offsetY + CGFloat(row) * pixelSize,

                        width: pixelSize,

                        height: pixelSize
                    )

                    context.fill(
                        Path(rectangle),
                        with: .color(color)
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Pixel Colors

    private func pixelColor(
        _ character: Character
    ) -> Color? {

        switch character {

        case "G":

            return Color.gold

        case "Y":

            return Color(
                rgb: 0xFFD777
            )

        case "P":

            return Color(
                rgb: 0x9895BF
            )

        case "W":

            return Color(
                rgb: 0xFFFBE7
            )

        case "T":

            return Color(
                rgb: 0x4F9A98
            )

        default:

            return nil
        }
    }
}

// MARK: - Preview

#Preview {

    ZStack {

        Color.night
            .ignoresSafeArea()

        VStack(spacing: 20) {

            HowToPlayArtwork(step: .introduction)
                .frame(height: 130)

            HowToPlayArtwork(step: .round)
                .frame(height: 130)

            HowToPlayArtwork(step: .winning)
                .frame(height: 130)

            HowToPlayArtwork(step: .privacy)
                .frame(height: 130)
        }
    }
}

import SwiftUI

extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16) / 255,
                  green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
    static let night = Color(rgb: 0x111029)
    static let panel = Color(rgb: 0x24224A)
    static let tile = Color(rgb: 0x34335D)
    static let gold = Color(rgb: 0xF6C85F)
}

struct Pixel: View {
    let name: String
    init(_ name: String) { self.name = name }
    var body: some View {
        Image(name).resizable().interpolation(.none).scaledToFit().accessibilityHidden(true)
    }
}

struct Glass: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).multilineTextAlignment(.center)
            .foregroundStyle(primary ? Color.night : Color.white)
            .padding(.horizontal, 13).padding(.vertical, 9)
            .frame(maxWidth: primary ? .infinity : nil, minHeight: primary ? 57 : 46)
            .samrahGlass(primary: primary)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct Skyline: View {
    var body: some View {
        Canvas { context, size in
            let u = size.width / 100
            func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                context.fill(Path(CGRect(x: x*u, y: y, width: w*u, height: h*u)), with: .color(color))
            }
            for (x,y) in [(12,0.45),(34,0.12),(69,0.24),(86,0.48),(20,0.76),(92,0.13)] {
                block(CGFloat(x), size.height * CGFloat(y), 0.8, 0.8, .white)
            }
            let moon = size.height * 0.28
            block(17,moon,5,5,.gold)
            block(18,moon-u,5,5,.night)
            block(21,moon+3*u,2,1,.gold)
            for (x,h): (CGFloat,CGFloat) in [(0,10),(5,23),(15,16),(21,29),(32,12),(65,15),(77,23),(88,30),(97,13)] {
                let y = size.height-h*u
                block(x,y,10,h+1,.tile)
                for a: CGFloat in [1,6] {
                    block(x+a,y-2*u,2,2,.tile)
                    block(x+a+1,y+3*u,1.5,3,.night)
                }
            }
        }.accessibilityHidden(true)
    }
}

struct SceneLayout<Header: View, Content: View>: View {
    let heightRatio: CGFloat
    @ViewBuilder var header: () -> Header
    @ViewBuilder var content: () -> Content
    var body: some View {
        GeometryReader { proxy in
            let height = max(32, proxy.size.height * heightRatio)
            ScrollView {
                VStack(spacing: 0) {
                    ZStack(alignment: .bottom) {
                        Skyline().padding(.bottom, -32)
                        header()
                    }
                    .frame(height: height)
                    content()
                        .padding(24)
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height - height)
                        .background(Color.panel, in: UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32))
                }
            }.scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.night.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.panel.frame(height: 0).background(Color.panel.ignoresSafeArea())
        }
    }
}

private struct Surface: ViewModifier {
    let primary: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduce
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let solid = reduce || contrast == .increased
        let base = primary ? Color.gold : Color.tile
        return content.background {
            if solid {
                shape.fill(base)
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(base.opacity(primary ? 0.95 : 0.85)))
                    .overlay(shape.fill(LinearGradient(colors: [.white.opacity(primary ? 0.42 : 0.14), .clear],
                                                       startPoint: .top, endPoint: .bottom)))
            }
        }
        .overlay(shape.stroke(.white.opacity(solid ? 0.85 : 0.38), lineWidth: solid ? 2 : 1)
            .allowsHitTesting(false))
    }
}

private struct ScreenHeading: ViewModifier {
    @AccessibilityFocusState(for: .voiceOver) private var focused: Bool

    func body(content: Content) -> some View {
        content.accessibilityAddTraits(.isHeader)
            .accessibilityFocused($focused)
            .task {
                do { try await Task.sleep(for: .milliseconds(360)) }
                catch { return }
                focused = true
            }
    }
}

extension View {
    func samrahGlass(primary: Bool = false) -> some View {
        modifier(Surface(primary: primary))
    }
    func screenHeading() -> some View { modifier(ScreenHeading()) }
}

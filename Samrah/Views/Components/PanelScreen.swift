import SwiftUI

// Shared screen layout: artwork on top, purple panel below
struct PanelScreen<Header: View, Content: View>: View {
    @ViewBuilder let header: Header
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            header
                .frame(maxWidth: .infinity)

            content
                .padding(.horizontal, 26)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                        .fill(Color.samrahPanel)
                        .ignoresSafeArea(edges: .bottom)
                }
        }
        .foregroundStyle(Color.samrahText)
        .background {
            Color.samrahBackground.ignoresSafeArea()
        }
    }
}

#Preview {
    PanelScreen {
        Image(decorative: "header_door")
            .resizable()
            .scaledToFit()
            .frame(height: 110)
    } content: {
        Text("محتوى الشاشة هنا")
    }
}

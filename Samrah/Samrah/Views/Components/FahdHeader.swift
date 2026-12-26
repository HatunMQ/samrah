import SwiftUI

// Fahd in front of the city. Used at the top of the welcome and home screens.
struct FahdHeader: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            Image(decorative: "header_city")
                .resizable()
                .scaledToFit()
                // Tucks the bottom of the city behind the panel
                .padding(.bottom, -27)

            Image(decorative: "story_character")
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(maxHeight: 247)
        }
    }
}

#Preview {
    FahdHeader()
        .background(Color.samrahBackground)
}

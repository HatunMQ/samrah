//
//  GameButton.swift
//  Samrah
//
//  Created by Lamya Alzahrani on 14/07/1448 AH.
//
import SwiftUI

struct GameButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.14, green: 0.13, blue: 0.29))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(
                    LinearGradient(colors: [Color(red: 0.98, green: 0.86, blue: 0.56),
                                            Color(red: 0.93, green: 0.71, blue: 0.29)],
                                   startPoint: .top, endPoint: .bottom),
                    in: .rect(cornerRadius: 18))
        }
    }
}

#Preview {
    GameButton(title: "وش صار؟") {}
        .padding()
}

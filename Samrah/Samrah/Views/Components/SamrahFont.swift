import SwiftUI

// All app fonts in one place. Each one scales with the user's text size setting.
extension Font {
    static let samrahTitle = Font.custom("GeezaPro-Bold", size: 24, relativeTo: .title2)
    static let samrahBody = Font.custom("GeezaPro", size: 16, relativeTo: .subheadline)
    static let samrahButton = Font.custom("GeezaPro-Bold", size: 19, relativeTo: .headline)
    static let samrahSmallButton = Font.custom("GeezaPro-Bold", size: 15, relativeTo: .subheadline)
    static let samrahPlayerName = Font.custom("GeezaPro-Bold", size: 17, relativeTo: .headline)
    static let samrahCaption = Font.custom("GeezaPro", size: 13, relativeTo: .caption)
    static let samrahCode = Font.custom("GeezaPro-Bold", size: 36, relativeTo: .largeTitle)
    static let samrahCodeDigit = Font.custom("GeezaPro-Bold", size: 33, relativeTo: .title)
}

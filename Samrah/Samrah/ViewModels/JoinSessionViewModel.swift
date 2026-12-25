import Foundation
import Observation

@MainActor
@Observable
final class JoinSessionViewModel {
    enum Phase {
        case entering
        case searching
        case notFound
    }

    let codeLength = 4
    var code = ""
    private(set) var phase: Phase = .entering

    var canJoin: Bool {
        code.count == codeLength && phase == .entering
    }

    func join() async -> Bool {
        guard canJoin else { return false }
        phase = .searching
        
        // Temporary: replace with the real network search
        try? await Task.sleep(for: .seconds(1))
        let found = code == "4829"

        phase = found ? .entering : .notFound
        return found
    }

    func tryAgain() {
        code = ""
        phase = .entering
    }
    
    // Keeps digits only and converts Arabic digits (٤٨٢٩) to 4829
    func cleanCode() {
        let digits = code
            .compactMap { $0.wholeNumberValue }
            .filter { (0...9).contains($0) }
            .prefix(codeLength)
        let cleaned = digits.map { String($0) }.joined()

        if cleaned != code {
            code = cleaned
        }
    }
}

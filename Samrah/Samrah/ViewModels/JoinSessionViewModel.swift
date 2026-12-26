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
    
    private let network: SessionNetwork

    init(network: SessionNetwork) {
        self.network = network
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
        
        let found = await network.join(code: code)
        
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

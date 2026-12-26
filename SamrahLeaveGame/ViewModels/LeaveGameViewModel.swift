import Combine
import Foundation
import UIKit

@MainActor
final class LeaveGameViewModel: ObservableObject {
    @Published private(set) var screen: LeaveScreen
    @Published private(set) var busy = false
    @Published var failed = false
    let context: LeaveContext
    private let service: any LeaveGameService

    init(context: LeaveContext, departed: String?, service: any LeaveGameService, completed: Bool = false) {
        self.context = context
        self.service = service
        screen = completed ? .success : (departed.map(LeaveScreen.departed) ?? .confirm)
    }

    var copy: (title: String, detail: String, primary: String, secondary: String?) {
        switch screen {
        case .success:
            return ("طلعت من الجلسة", "نلتقي في سمرة ثانية!", "الرئيسية", nil)
        case .departed(let name):
            return ("\(name) غادر الجلسة", "بنكمل باللاعبين الموجودين. دوره ما ينكشف لين النهاية.", "كمّل", "غادر الجلسة")
        case .confirm:
            switch context {
            case .player:
                return ("بتطلع من الجلسة؟", "إذا طلعت ما تقدر ترجع لنفس الجولة، لكن تقدر ترجع وتكمّل معنا جولة ثانية.", "ارجع للجلسة", "تأكيد المغادرة")
            case .host(let next):
                return ("بتغادر الجلسة؟", "أنت صاحب الجلسة. \(next.name) بتستلمها والباقين يكمّلون.", "ارجع للجلسة", "سلّم الجلسة")
            case .soleHost:
                return ("بتقفل الجلسة؟", "أنت لحالك. إذا طلعت ينتهي الكود.", "رجوع", "إقفال الجلسة")
            }
        }
    }

    func secondary(vibrate: Bool) {
        guard !busy, screen != .success else { return }
        if case .departed = screen {
            screen = .confirm
            return
        }
        busy = true
        Task {
            defer { busy = false }
            do {
                switch context {
                case .player: try await service.leave()
                case .host(let next):
                    guard !next.id.isEmpty else { throw URLError(.badURL) }
                    try await service.transferHostAndLeave(to: next.id)
                case .soleHost: try await service.closeSession()
                }
                screen = .success
                if vibrate { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            } catch {
                failed = true
                if vibrate { UINotificationFeedbackGenerator().notificationOccurred(.error) }
            }
        }
    }
}

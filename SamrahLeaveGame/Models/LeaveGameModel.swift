import Foundation

struct LeavePlayer {
    let id: String
    let name: String
}

enum LeaveContext {
    case player
    case host(successor: LeavePlayer)
    case soleHost
}

enum LeaveScreen: Hashable {
    case confirm, success, departed(String)
}


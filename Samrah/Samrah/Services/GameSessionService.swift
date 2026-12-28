//
//  GameSessionService.swift
//  Samrah
//
//  طبقة الاتصال بين الجوالات (على جوال كل لاعب).
//  الشاشات ما تعرف وش يصير في الشبكة، تكلم هالطبقة بس.
//  التطبيق الحقيقي لها موجود في NetworkGameSession.swift
//

import Foundation

protocol GameSessionService: AnyObject {
    /// اللاعب اللي على هالجوال (اسمه من "وش نناديك؟")
    var me: Player { get }
    /// كل اللاعبين في الجلسة مع اللاعب نفسه (من "اكتملت اللمّة")
    var players: [Player] { get }
    /// دوري وربعي في العصابة (يوصل من المضيف)
    var myAssignment: RoleAssignment { get }
    /// مدة اتفاق العصابة بالثواني (العداد الحقيقي على جوال المضيف)
    var gangChooseDuration: Int { get }
    /// Seconds the guardian or tracker has to choose
    var soloChooseDuration: Int { get }
    /// True on the phone that created the session
    var isHost: Bool { get }
    /// The player whose phone plays Fahd's voice for the room
    var narratorID: String? { get }

    /// Every message the host sends to this phone, except the role itself
    var onMessage: ((GameMessage) -> Void)? { get set }

    /// Sends a message to the host
    func sendToHost(_ message: GameMessage)
}

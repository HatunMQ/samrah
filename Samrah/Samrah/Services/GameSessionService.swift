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
    /// True on the phone that created the session
    var isHost: Bool { get }

    /// Host to everyone: all players understood their roles
    var onNightStarted: (() -> Void)? { get set }
    /// المضيف ← العصابة: اختيارات الكل تغيرت
    var onGangChoicesChanged: ((GangChoicesUpdate) -> Void)? { get set }
    /// المضيف ← العصابة: اتفقتوا / انتهى الوقت
    var onGangResult: ((GangResult) -> Void)? { get set }

    /// Tells the host that this player understood their role
    func sendRoleUnderstood()
    /// العصابة فتحت شاشة الاختيار: المضيف يبدأ العداد
    func startGangRound()
    /// أرسل اختياري للمضيف
    func sendGangChoice(_ choice: GangChoice)
}

//
//  GameSessionService.swift
//  Samrah
//
//  طبقة الاتصال بين الجوالات (على جوال كل لاعب).
//  الشاشات ما تعرف وش يصير في الشبكة، تكلم هالطبقة بس.
//
//  👩‍💻 للمياء: سوّي كلاس يطبّق GameSessionService بالـ Network framework:
//  - me و players: من شاشة "وش نناديك؟" و "اكتملت اللمّة"
//  - myAssignment: يوصل من المضيف (GameMessage.roleAssignment)
//  - لما توصل رسالة من المضيف، نادي onGangChoicesChanged أو onGangResult
//  - sendGangChoice و startGangRound: أرسليها للمضيف (GameMessage)
//  وعلى جوال المضيف شغّلي GameHostEngine (في GameHostEngine.swift).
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

    /// المضيف ← العصابة: اختيارات الكل تغيرت
    var onGangChoicesChanged: ((GangChoicesUpdate) -> Void)? { get set }
    /// المضيف ← العصابة: اتفقتوا / انتهى الوقت
    var onGangResult: ((GangResult) -> Void)? { get set }

    /// العصابة فتحت شاشة الاختيار: المضيف يبدأ العداد
    func startGangRound()
    /// أرسل اختياري للمضيف
    func sendGangChoice(_ choice: GangChoice)
}

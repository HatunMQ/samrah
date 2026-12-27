//
//  GamePhase.swift
//  Samrah
//
//  كل شاشة في اللعبة لها مرحلة هنا، و GameFlowView يعرض الشاشة حسب المرحلة.
//  الأسماء نفسها عند لمياء.
//

import Foundation

enum GamePhase: String, Codable {
    case storyIntro                 // سرد القصة: يا أهل الحارة
    case rolePrivateMessage         // عندك رسالة خاصة (قبل سماع الدور)
    case roleReveal                 // كشف الدور
    case roleWaiting                // ننتظر الباقين يفهمون أدوارهم
    case nightStart                 // حلّ الليل
    case gangWake                   // جاء دور العصابة
    case gangPrivateMessage         // عندك رسالة خاصة (للعصابة)
    case gangChoose                 // مين تختارون؟
    case gangWaiting                // بانتظار الاتفاق
    case gangAgreed                 // اتفقتوا (وقت نوم العصابة)
    case gangTimeUp                 // انتهى الوقت (وقت نوم العصابة)
    case guardianWake
    case guardianChoose
    case guardianDone
    case trackerWake
    case trackerChoose
    case trackerResult
    case sunrise                    // طلع الصباح
    case nightResult                // فلان طلع الليلة / ما أحد طلع
    case discussion                 // وش سمعتوا؟
    case voteChoose                 // تشك في مين؟ / تعادل التصويت
    case voteDone                   // تم تسجيل صوتك
    case voteTimeUp                 // انتهى وقت التصويت
    case voteResult                 // أهل الحارة طلّعوا فلان / ما أحد طلع
    case gameOver                   // مين فاز؟
}

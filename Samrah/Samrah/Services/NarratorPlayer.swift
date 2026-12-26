//
//  NarratorPlayer.swift
//  Samrah
//
//  مشغّل صوت الراوي.
//  كل شاشة لها مفتاح صوت (AudioKey). لما توصلكم الأصوات:
//  1) حطوا الملف في مجلد Sounds
//  2) اكتبوا اسم الملف (بدون الامتداد) جنب المفتاح تحت
//  لو الملف مو موجود، التطبيق يكمل عادي بدون صوت (ما يطيح).
//

import AVFoundation

enum AudioKey: String, CaseIterable {
    case storyIntro          = "intro_story"           // سرد القصة بداية الجولة
    case privateMessage      = "private_message"       // يرفعون الجوال لسماع الأدوار
    case soundTest           = "sound_test"            // ⏳ ما وصل للحين
    case roleGang            = "role_gang"             // تحديد إنه من العصابة
    case roleGuardian        = "role_guard"            // تحديد إنه حارس الحارة
    case roleTracker         = "role_tracker"          // تحديد إنه قصّاص أثر
    case roleCitizen         = "role_citizen"          // تحديد إنه من أهل الحارة
    case nightFirst          = "night_first"           // دخول أول ليل بس
    case nightStart          = "night_start"           // دخول الليل بقية الجولات
    case gangWake            = "gang_wake"             // وقت صحصحة العصابة
    case gangChooseFirst     = "gang_choose_first_1"   // شرح الاختيار للعصابة أول ليلة بس (خيار ١)
    case gangSleep           = "gang_sleep"            // وقت نوم العصابة (شاشة اتفقتوا وانتهى الوقت)

    var fileName: String { rawValue }
}

final class NarratorPlayer {
    static let shared = NarratorPlayer()

    private var player: AVAudioPlayer?
    private(set) var lastKey: AudioKey?
    private let extensions = ["mp3", "m4a", "wav"]

    private init() {}

    /// يشغّل صوت الراوي. لو فيه صوت شغّال يوقفه ويشغّل الجديد.
    /// يرجّع مدة الصوت بالثواني (صفر لو الملف مو موجود).
    @discardableResult
    func play(_ key: AudioKey, muted: Bool = false) -> TimeInterval {
        lastKey = key
        guard let url = url(for: key) else {
            print("🔇 صوت الراوي مو موجود بعد: \(key.fileName)")
            return 0
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try AVAudioSession.sharedInstance().setActive(true)
            player?.stop()
            player = try AVAudioPlayer(contentsOf: url)
            player?.volume = muted ? 0 : 1
            player?.prepareToPlay()
            player?.play()
            return player?.duration ?? 0
        } catch {
            print("⚠️ خطأ في تشغيل الصوت: \(error)")
            return 0
        }
    }

    /// إعادة النداء: يعيد آخر صوت انشغل
    func replay() {
        if let lastKey { play(lastKey) }
    }

    func stop() {
        player?.stop()
    }

    private func url(for key: AudioKey) -> URL? {
        for ext in extensions {
            if let url = Bundle.main.url(forResource: key.fileName, withExtension: ext) {
                return url
            }
        }
        return nil
    }
}

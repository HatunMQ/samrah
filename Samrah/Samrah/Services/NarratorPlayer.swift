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
    case gangSleep           = "gang_sleep"            // وقت نوم العصابة
    case guardianWake        = "guard_wake"            // جاء دور حارس الحارة
    case trackerWake         = "tracker_wake"          // جاء دور قصّاص الأثر
    case trackerRight        = "tracker_right"         // اللي فحصه من العصابة
    case trackerWrong        = "tracker_wrong"         // اللي فحصه من أهل الحارة
    case morning             = "morning"               // طلع الصباح
    case nightResult         = "night_result"          // أحد طلع الليلة
    case noOneOut            = "no_one"                // ما أحد طلع
    case discussion          = "discussion"            // بداية النقاش
    case voting              = "voting"                // بداية التصويت
    case votedOut            = "voted_out"             // أهل الحارة طلّعوا أحد
    case tie                 = "tie"                   // تعادل مرة ثانية
    case voteAgain           = "vote_again"            // ⏳ ما وصل للحين: تعادل التصويت، صوّتوا مرة ثانية
    case gangWins            = "gang_wins"             // ⏳ ما وصل للحين: فازت العصابة
    case citizensWin         = "citizens_win"          // ⏳ ما وصل للحين: فازوا أهل الحارة

    var fileName: String { rawValue }

    /// Secret audio plays from the earpiece, so only the player hears it
    var isSecret: Bool {
        switch self {
        case .soundTest, .roleGang, .roleGuardian, .roleTracker, .roleCitizen,
             .gangChooseFirst, .trackerRight, .trackerWrong:
            return true
        default:
            return false
        }
    }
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
        player?.stop()
        guard let url = url(for: key) else {
            print("🔇 صوت الراوي مو موجود بعد: \(key.fileName)")
            return 0
        }
        do {
            try prepareSpeaker(for: key)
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

    /// The earpiece for secrets, the loudspeaker for everything else
    private func prepareSpeaker(for key: AudioKey) throws {
        let audioSession = AVAudioSession.sharedInstance()
        if key.isSecret {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
        } else {
            try audioSession.setCategory(.playback, mode: .spokenAudio)
        }
        try audioSession.setActive(true)
    }

    /// Length of a sound without playing it. Zero if the file is missing.
    func duration(of key: AudioKey) -> TimeInterval {
        guard let url = url(for: key),
              let sound = try? AVAudioPlayer(contentsOf: url) else { return 0 }
        return sound.duration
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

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
import Observation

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
    case gangSleep           = "gang_sleep"            // وقت نوم العصابة
    case guardianWake        = "guard_wake"            // جاء دور حارس الحارة
    case guardianSleep       = "guard_sleep"           // وقت نوم الحارس
    case trackerWake         = "tracker_wake"          // جاء دور قصّاص الأثر
    case trackerRight        = "tracker_right"         // اللي فحصه من العصابة
    case trackerWrong        = "tracker_wrong"         // اللي فحصه من أهل الحارة
    case trackerSleep        = "tracker_sleep"         // وقت نوم قصّاص الأثر
    case morning             = "morning"               // طلع الصباح
    case nightResult         = "night_result"          // أحد طلع الليلة
    case noOneOut            = "no_one"                // ما أحد طلع
    case discussion          = "discussion"            // بداية النقاش
    case voting              = "voting"                // بداية التصويت
    case votedOut            = "voted_out"             // أهل الحارة طلّعوا أحد
    case tie                 = "tie"                   // تعادل مرة ثانية
    case noVotes             = "no_votes"              // ما أحد صوّت
    case voteAgain           = "vote_again"            // تعادل التصويت، صوّتوا مرة ثانية
    case gangWins            = "gang_wins"             // فازت العصابة
    case citizensWin         = "citizens_win"          // فازوا أهل الحارة
    case winMusic            = "win_music"             // موسيقى الفوز، قبل كلام فهد
    case nightAmbience       = "night_ambience"        // صوت الليل الهادي، ورا كلام فهد

    var fileName: String { rawValue }

    /// The sound that sends a role back to sleep
    static func sleep(of role: Role) -> AudioKey {
        switch role {
        case .guardian: return .guardianSleep
        case .tracker:  return .trackerSleep
        case .gang, .citizen: return .gangSleep
        }
    }

    /// Secret audio plays from the earpiece, so only the player hears it
    var isSecret: Bool {
        switch self {
        case .soundTest, .roleGang, .roleGuardian, .roleTracker, .roleCitizen,
             .trackerRight, .trackerWrong:
            return true
        default:
            return false
        }
    }
}

@Observable
final class NarratorPlayer {
    static let shared = NarratorPlayer()

    private(set) var isPlaying = false
    /// True when this phone has a sound the player can stop or hear again
    private(set) var canReplay = false

    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var finishTask: Task<Void, Never>?
    @ObservationIgnored private var music: AVAudioPlayer?
    @ObservationIgnored private var musicTask: Task<Void, Never>?
    @ObservationIgnored private var nightSound: AVAudioPlayer?
    /// True from the night's start to the morning, even on a phone that doesn't play Fahd
    @ObservationIgnored private var isNight = false
    /// The night sound is silent for the whole tracker's turn, in every game
    @ObservationIgnored private var isNightHushed = false
    @ObservationIgnored private let proximity = ProximityService()
    private let extensions = ["mp3", "m4a", "wav"]

    private init() {}

    // MARK: - التشغيل

    /// يشغّل صوت الراوي. لو فيه صوت شغّال يوقفه ويشغّل الجديد.
    /// يرجّع مدة الصوت بالثواني (صفر لو الملف مو موجود).
    @discardableResult
    func play(_ key: AudioKey, muted: Bool = false) -> TimeInterval {
        stop()
        guard let url = url(for: key) else {
            print("🔇 صوت الراوي مو موجود بعد: \(key.fileName)")
            // The button still shows, so all phones look the same
            canReplay = !key.isSecret
            return 0
        }
        do {
            try prepareSpeaker(for: key)
            updateNightSound(for: key, muted: muted)
            let sound = try AVAudioPlayer(contentsOf: url)
            // The settings turn off secrets here. For the public voice, GameStore mutes it.
            guard !key.isSecret || SettingsStore().isOn(.narrator) else { return sound.duration }

            sound.prepareToPlay()
            player = sound

            // Secrets wait for the ear, unless the player wears headphones
            if key.isSecret && !usesHeadphones {
                playAtEar()
                return sound.duration
            }

            canReplay = !key.isSecret
            // A muted phone stays silent until its player asks for the sound. Secrets always play.
            if !muted || key.isSecret { start(sound) }
            return sound.duration
        } catch {
            print("⚠️ خطأ في تشغيل الصوت: \(error)")
            return 0
        }
    }

    private func start(_ sound: AVAudioPlayer) {
        sound.play()
        isPlaying = true
        balanceNightSound()
        finishTask?.cancel()
        finishTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(sound.duration))
            if Task.isCancelled { return }
            self?.isPlaying = false
            self?.balanceNightSound()
        }
    }

    /// إعادة الصوت من أوله
    func replay() {
        guard canReplay, let player else { return }
        player.currentTime = 0
        playNightSoundWithReplay()
        start(player)
    }

    /// Stops everything on this phone, but it can still be replayed
    func silence() {
        stopVoice()
        nightSound?.pause()
    }

    private func stopVoice() {
        finishTask?.cancel()
        musicTask?.cancel()
        music?.stop()
        music = nil
        player?.pause()
        isPlaying = false
        balanceNightSound()
    }

    /// Stops the voice and forgets it. The night sound keeps going between the screens.
    func stop() {
        stopVoice()
        player = nil
        canReplay = false
        proximity.stopMonitoring()
    }

    // MARK: - موسيقى الفوز
    /// A short tune plays first, then Fahd says who won
    func playWin(_ key: AudioKey, muted: Bool) {
        stop()
        stopNightSound()
        if muted { return }

        // Without the tune, Fahd speaks right away
        guard SettingsStore().isOn(.soundEffects),
              let musicURL = url(for: .winMusic),
              let music = try? AVAudioPlayer(contentsOf: musicURL),
              (try? prepareSpeaker(for: key)) != nil else {
            play(key)
            return
        }

        self.music = music
        music.play()
        musicTask = Task { [weak self] in
            // The tune is fading out by now
            try? await Task.sleep(for: .seconds(3))
            if Task.isCancelled { return }
            self?.speakAfterMusic(key)
        }
    }

    // Doesn't stop the tune, so its end isn't cut
    private func speakAfterMusic(_ key: AudioKey) {
        guard let url = url(for: key),
              let voice = try? AVAudioPlayer(contentsOf: url) else { return }
        player = voice
        start(voice)
    }

    // MARK: - صوت الليل

    /// Starts with the night and ends with the morning, on the phone that plays Fahd.
    /// Another phone starts it when its player asks to hear Fahd again.
    ///
    /// It is silent during the tracker's turn. The secret result moves this phone's sound
    /// to the earpiece, so a sound that stopped only then would give the tracker away.
    private func updateNightSound(for key: AudioKey, muted: Bool) {
        switch key {
        case .nightFirst, .nightStart:
            stopNightSound()
            isNight = true
            if !muted { startNightSound() }
        case .trackerWake:
            isNightHushed = true
            balanceNightSound()
        case .trackerSleep:
            isNightHushed = false
            if !muted { nightSound?.play() }
            balanceNightSound()
        case .gangWake, .gangSleep, .guardianWake, .guardianSleep, .trackerRight, .trackerWrong:
            break // The night goes on
        default:
            stopNightSound()
        }
    }

    /// A phone that was silent has no night sound yet, so it starts one
    private func playNightSoundWithReplay() {
        guard isNight else { return }
        if let nightSound {
            nightSound.play()
        } else {
            startNightSound()
        }
    }

    private func startNightSound() {
        guard SettingsStore().isOn(.soundEffects),
              let url = url(for: .nightAmbience),
              let sound = try? AVAudioPlayer(contentsOf: url) else { return }
        sound.numberOfLoops = -1 // Repeats until we stop it
        sound.volume = 0
        sound.play()
        nightSound = sound
        balanceNightSound()
    }

    func stopNightSound() {
        nightSound?.stop()
        nightSound = nil
        isNight = false
        isNightHushed = false
    }

    /// Lower while Fahd speaks, so his words stay clear
    private func balanceNightSound() {
        let volume: Float = isNightHushed ? 0 : (isPlaying ? 0.25 : 1)
        nightSound?.setVolume(volume, fadeDuration: 1)
    }

    // MARK: - الصوت السري

    /// Plays only while the phone is at the ear, and pauses when it moves away.
    /// Raising it again continues the sound, or repeats it if it was finished.
    private func playAtEar() {
        proximity.onChange = { [weak self] isNear in
            if isNear {
                self?.player?.play()
            } else {
                self?.player?.pause()
            }
        }
        proximity.startMonitoring()

        // The phone may already be at the ear
        if proximity.isNear { player?.play() }
    }

    // Headphones are already private, so secrets don't need the ear
    private var usesHeadphones: Bool {
        let headphones: [AVAudioSession.Port] = [.headphones, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE]
        return AVAudioSession.sharedInstance().currentRoute.outputs
            .contains { headphones.contains($0.portType) }
    }

    /// The earpiece for secrets, the loudspeaker for everything else
    private func prepareSpeaker(for key: AudioKey) throws {
        let audioSession = AVAudioSession.sharedInstance()
        if key.isSecret {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
            // iOS turns vibrations off in this mode unless we ask for them
            try audioSession.setAllowHapticsAndSystemSoundsDuringRecording(true)
        } else {
            try audioSession.setCategory(.playback, mode: .spokenAudio)
        }
        try audioSession.setActive(true)
    }

    // MARK: - الملفات

    /// Length of a sound without playing it. Zero if the file is missing.
    func duration(of key: AudioKey) -> TimeInterval {
        guard let url = url(for: key),
              let sound = try? AVAudioPlayer(contentsOf: url) else { return 0 }
        return sound.duration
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

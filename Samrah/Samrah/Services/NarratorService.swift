//
//  NarratorService.swift
//  Samrah
//
//  Created by Raneem Marzouq Albogami on 16/07/1448 AH.
//

import AVFoundation

final class NarratorService {
    private var player: AVAudioPlayer?
    private let speech = AVSpeechSynthesizer()

    // يشغل تسجيل الراوي، وإذا ما لقى الملف يقرأ النص بصوت الجهاز
    func play(_ file: String?, fallback: String) {
        stop()
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)

        for ext in ["m4a", "mp3", "wav"] {
            if let file, let url = Bundle.main.url(forResource: file, withExtension: ext) {
                player = try? AVAudioPlayer(contentsOf: url)
                player?.play()
                return
            }
        }
        let utterance = AVSpeechUtterance(string: fallback)
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
        speech.speak(utterance)
    }

    func stop() {
        player?.stop()
        speech.stopSpeaking(at: .immediate)
    }
}

import AVFoundation

/// Overlapping one-shots with a small pitch wobble, plus a music bed that ducks on explosions.
final class SoundBoard {
    static let shared = SoundBoard()

    private var live: [AVAudioPlayer] = []
    private var music: AVAudioPlayer?
    private var bedVolume: Float = 0.16
    private var duckGeneration = 0
    private var prepared = false

    private init() {}

    func playCanyon() {
        prepare()
        loop("canyon", volume: 0.16)
    }

    func playCity() {
        prepare()
        loop("city", volume: 0.12)
    }

    func playShot(power: CGFloat) {
        play("shot", volume: 0.9)
        let rate = 0.82 + Float(min(1, max(0, power))) * 0.36
        play("whistle", volume: 0.7, rate: rate, jitter: 0.03)
    }

    func playHit(heavy: Bool) {
        if heavy {
            play("crumble", volume: 0.9)
            play("thump", volume: 0.72, jitter: 0.04)
            play("debris", volume: 0.62)
        } else {
            play("hit", volume: 0.84)
            play("debris", volume: 0.4)
        }
    }

    func playBoom() {
        play("boom", volume: 1, jitter: 0.05)
        play("thump", volume: 0.86, jitter: 0.04)
        play("debris", volume: 0.72)
        duck()
    }

    func playCheer() {
        play("cheer", volume: 0.85, jitter: 0.04)
    }

    func playTap() {
        play("tap", volume: 0.55, jitter: 0.08)
    }

    func playDeny() {
        play("deny", volume: 0.62, jitter: 0.02)
    }

    func playScatter() {
        play("debris", volume: 0.42, jitter: 0.1)
    }

    private func file(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "wav")
    }

    private func prepare() {
        guard !prepared else { return }
        prepared = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func loop(_ name: String, volume: Float) {
        guard let url = file(name) else { return }
        if music?.url == url, music?.isPlaying == true {
            bedVolume = volume
            return
        }
        music?.stop()
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        bedVolume = volume
        player.numberOfLoops = -1
        player.volume = volume
        player.prepareToPlay()
        player.play()
        music = player
    }

    private func play(_ name: String, volume: Float, rate: Float = 1, jitter: Float = 0.08) {
        prepare()
        guard let url = file(name) else { return }
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.enableRate = true
        player.rate = min(2, max(0.5, rate + Float.random(in: -jitter...jitter)))
        player.volume = volume
        player.prepareToPlay()
        player.play()
        live.append(player)
        live.removeAll { !$0.isPlaying }
    }

    private func duck() {
        guard let music else { return }
        duckGeneration += 1
        let token = duckGeneration
        music.setVolume(bedVolume * 0.3, fadeDuration: 0.05)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, token == self.duckGeneration else { return }
            self.music?.setVolume(self.bedVolume, fadeDuration: 0.28)
        }
    }
}

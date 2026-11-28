//
//  SoundEffects.swift
//  Eggtimer
//
//  효과음: 알에 금 갈 때 "딱", 부화 순간 "팡", 레어 등장·진화 때 반짝임.
//  원본은 레포의 audio/source/, 앱에 들어가는 다듬은 파일은 Resources/Sounds/
//  (scripts/make_sounds.py가 만든다). 압축 없는 CAF라 눌렀을 때 바로 소리가 난다.
//
//  오디오 세션 규칙: iOS 기본값(.soloAmbient)은 유저가 듣던 음악을 끊는다. 그래서 앱 시작 때
//  (EggtimerApp.init) 바로 .ambient(다른 앱 음악과 섞임 + 무음 스위치를 따름)로 바꾸고, 효과음도 그 세션으로 낸다. 집중 음악이 도는 중엔
//  FocusMusic이 세션을 바꿔두므로 여기서 건드리지 않는다.
//

import AVFoundation

/// 효과음 종류와 "언제 무엇을 낼지" 규칙(순수 로직 — SoundEffectsTests).
/// Rarity 비교가 앱 기본 격리(MainActor)라 이 타입도 같은 격리에 둔다(호출부는 전부 화면 코드).
enum SoundEffect: String, CaseIterable {
    case crackSmall = "sfx_crack_small"
    case crackBig = "sfx_crack_big"
    case hatchPop = "sfx_hatch_pop"
    case sparkle = "sfx_sparkle"

    /// 번들 안 파일 이름(확장자 caf 제외).
    var fileName: String { rawValue }

    /// 금 단계가 올라갔을 때 낼 소리. 4단계부터는 부화가 가까우니 더 큰 "딱-찌직".
    /// 단계가 그대로거나 내려가면(새 알 받기) 소리 없음.
    static func crack(from old: Int, to new: Int) -> SoundEffect? {
        guard new > old else { return nil }
        return new >= 4 ? .crackBig : .crackSmall
    }

    /// 캐릭터가 빛 속에서 나올 때의 반짝임. 레어 이상만 — 흔한 캐릭터와 차이를 귀로도 느끼게.
    static func reveal(for rarity: Rarity) -> SoundEffect? {
        rarity >= .rare ? .sparkle : nil
    }
}

/// 앱 전체 오디오 세션 전환. 효과음과 집중 음악이 같은 세션을 쓰므로 한 곳에서 정한다.
enum AppAudioSession {
    /// 효과음만 낼 때: 다른 앱 음악과 섞이고, 무음 스위치를 켜면 조용해진다.
    static func useAmbient() { set(.ambient, options: []) }

    /// 집중 음악을 틀 때: 유저가 설정에서 직접 켠 음악이라 무음 스위치와 관계없이 들린다.
    /// 다른 앱 음악은 끊지 않고 섞는다.
    static func useMusic() { set(.playback, options: [.mixWithOthers]) }

    private static func set(_ category: AVAudioSession.Category, options: AVAudioSession.CategoryOptions) {
        let session = AVAudioSession.sharedInstance()
        if session.category != category || session.categoryOptions != options {
            try? session.setCategory(category, options: options)
        }
        try? session.setActive(true)   // 실패해도 소리만 안 날 뿐 화면 연출은 그대로
    }
}

/// 효과음 재생기. 파일을 처음 한 번만 읽어 두고 재사용한다.
final class SoundPlayer {
    static let shared = SoundPlayer()
    private var players: [SoundEffect: AVAudioPlayer] = [:]

    private init() {}

    /// 화면 진입 때 미리 읽어 둔다. 부화 순간에 처음 읽으면 소리가 늦게 난다.
    func prepare() {
        for effect in SoundEffect.allCases { _ = player(for: effect) }
    }

    /// - Parameter enabled: 설정의 효과음 스위치. 꺼져 있으면 아무것도 안 한다.
    func play(_ effect: SoundEffect?, enabled: Bool) {
        guard enabled, let effect, let player = player(for: effect) else { return }
        if !FocusMusic.shared.isPlaying && !PreviewPlayer.isActive { AppAudioSession.useAmbient() }
        player.currentTime = 0
        player.play()
    }

    private func player(for effect: SoundEffect) -> AVAudioPlayer? {
        if let cached = players[effect] { return cached }
        guard let url = Bundle.main.url(forResource: effect.fileName, withExtension: "caf"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        players[effect] = player
        return player
    }
}

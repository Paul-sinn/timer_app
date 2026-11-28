//
//  SoundEffectsTests.swift
//  EggtimerTests
//
//  "언제 어떤 소리를 내나" 규칙과 소리 파일이 앱 번들에 실제로 들어갔는지 검증한다.
//  재생 자체(AVAudioPlayer)는 기기에서 귀로 확인한다 — 여기선 규칙만.
//

import Testing
import Foundation
import AVFoundation
@testable import Eggtimer

@MainActor   // AppSettings·FocusMusic이 앱 타깃 기본 격리(MainActor)라 같은 격리에서 읽는다
struct SoundEffectsTests {

    // MARK: - 알 금 소리

    @Test func crackSoundOnlyWhenStageGoesUp() {
        // 앞 단계는 작은 "딱", 4단계부터는 "딱-찌직" — 부화가 가까울수록 소리가 커진다.
        #expect(SoundEffect.crack(from: 0, to: 1) == .crackSmall)
        #expect(SoundEffect.crack(from: 2, to: 3) == .crackSmall)
        #expect(SoundEffect.crack(from: 3, to: 4) == .crackBig)
        #expect(SoundEffect.crack(from: 4, to: 5) == .crackBig)
        // 복귀 후 한 번에 여러 단계가 올라도 한 번만, 도착 단계 기준.
        #expect(SoundEffect.crack(from: 1, to: 5) == .crackBig)
    }

    @Test func noCrackSoundWhenStageStaysOrResets() {
        #expect(SoundEffect.crack(from: 2, to: 2) == nil)
        #expect(SoundEffect.crack(from: 5, to: 0) == nil)   // 새 알 받기 = 리셋, 금 가는 게 아니다
    }

    // MARK: - 등장 반짝임

    @Test func sparkleOnlyForRareAndLegendary() {
        #expect(SoundEffect.reveal(for: .common) == nil)
        #expect(SoundEffect.reveal(for: .uncommon) == nil)
        #expect(SoundEffect.reveal(for: .rare) == .sparkle)
        #expect(SoundEffect.reveal(for: .legendary) == .sparkle)
    }

    // MARK: - 집중 음악

    @Test func musicPlaysOnlyWhileFocusingInForeground() {
        #expect(FocusMusic.shouldPlay(enabled: true, isRunning: true, isForeground: true))
        #expect(!FocusMusic.shouldPlay(enabled: false, isRunning: true, isForeground: true))   // 설정에서 끔
        #expect(!FocusMusic.shouldPlay(enabled: true, isRunning: false, isForeground: true))   // 대기·일시정지·휴식
        #expect(!FocusMusic.shouldPlay(enabled: true, isRunning: true, isForeground: false))   // 앱을 벗어남
    }

    // MARK: - 설정 기본값

    @Test func soundEffectsDefaultOnAndMusicDefaultOff() {
        // 효과음은 무음 스위치를 따르니 기본 켬. 음악은 유저가 듣던 음악과 겹칠 수 있어 직접 켜게 한다.
        #expect(AppSettings.soundEffectsDefault == true)
        #expect(AppSettings.focusMusicDefault == false)
        #expect(AppSettings.soundEffectsKey != AppSettings.focusMusicKey)
    }

    // MARK: - 번들

    @Test func everySoundFileIsBundled() {
        for effect in SoundEffect.allCases {
            #expect(Bundle.main.url(forResource: effect.fileName, withExtension: "caf") != nil,
                    "\(effect.fileName).caf 가 앱 번들에 없다")
        }
        for world in World.allCases {
            #expect(FocusMusic.fileURL(for: world) != nil, "\(world.rawValue) 집중 음악 파일이 앱 번들에 없다")
        }
    }

    // MARK: - 월드별 집중 음악

    @Test func focusMusicTrackPerWorld() {
        // 기본 월드는 1.1 곡 그대로, 크리스마스는 오르골 곡. 월드마다 다른 파일이어야 바꾸면 곡이 바뀐다.
        #expect(World.classic.focusMusicTrack == "music_focus_loop")
        #expect(World.christmas.focusMusicTrack == "music_focus_loop_christmas")
        #expect(Set(World.allCases.map(\.focusMusicTrack)).count == World.allCases.count)
    }

    @Test func allMusicTracksShareOneFormat() throws {
        // FocusMusic은 플레이어 노드를 처음 곡의 형식으로 한 번만 잇는다 → 곡을 바꿔도 형식이 같아야 한다.
        let formats = try World.allCases.map { world in
            let url = try #require(FocusMusic.fileURL(for: world))
            let f = try AVAudioFile(forReading: url).processingFormat
            return "\(f.sampleRate)/\(f.channelCount)"
        }
        #expect(Set(formats).count == 1, "곡마다 형식이 다르다: \(formats)")
    }
}

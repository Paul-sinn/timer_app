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
import SwiftUI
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

    /// 전화·Siri·알람이 끝나고 시스템이 "이어 틀어도 된다"고 할 때만 다시 튼다.
    /// 실제 알림의 값은 NSNumber라 테스트도 NSNumber로 넣는다.
    @Test func musicResumesOnlyWhenInterruptionEndsWithShouldResume() {
        func info(_ type: AVAudioSession.InterruptionType, shouldResume: Bool) -> [AnyHashable: Any] {
            var info: [AnyHashable: Any] = [AVAudioSessionInterruptionTypeKey: NSNumber(value: type.rawValue)]
            if shouldResume {
                info[AVAudioSessionInterruptionOptionKey] =
                    NSNumber(value: AVAudioSession.InterruptionOptions.shouldResume.rawValue)
            }
            return info
        }
        #expect(FocusMusic.resumesAfterInterruption(info(.ended, shouldResume: true)))
        #expect(!FocusMusic.resumesAfterInterruption(info(.ended, shouldResume: false)))   // 시스템이 이어 틀지 말라고 함
        #expect(!FocusMusic.resumesAfterInterruption(info(.began, shouldResume: true)))    // 아직 끊기는 중
        #expect(!FocusMusic.resumesAfterInterruption(nil))
    }

    /// 전화·Siri가 세션을 가져가는 순간(began)을 알아본다 — 엔진이 멈췄으니 isPlaying도 내려야 한다.
    @Test func interruptionBeganIsRecognized() {
        func info(_ type: AVAudioSession.InterruptionType) -> [AnyHashable: Any] {
            [AVAudioSessionInterruptionTypeKey: NSNumber(value: type.rawValue)]
        }
        #expect(FocusMusic.interruptionBegan(info(.began)))
        #expect(!FocusMusic.interruptionBegan(info(.ended)))
        #expect(!FocusMusic.interruptionBegan(nil))
    }

    /// 제어센터·알림 배너·결제 창(.inactive)에선 음악을 끄지 않는다. 앱을 떠났을 때(.background)만 끈다.
    @Test func musicKeepsPlayingUnderSystemOverlays() {
        #expect(FocusMusic.isForeground(.active))
        #expect(FocusMusic.isForeground(.inactive))
        #expect(!FocusMusic.isForeground(.background))
    }

    /// 우리가 멈춘 엔진은 예약한 소리가 남아 있어 이어 튼다. 시스템이 멈췄으면(전화·출력 변경) 다시 건다.
    @Test func musicResumesWhereItPausedUnlessTheSystemStoppedIt() {
        #expect(!FocusMusic.requeues(engineRunning: false, pausedByUs: true))    // 일시정지 → 이어서
        #expect(FocusMusic.requeues(engineRunning: false, pausedByUs: false))    // 시스템이 멈춤 → 처음부터
        #expect(!FocusMusic.requeues(engineRunning: true, pausedByUs: false))    // 돌고 있음 → 그대로
    }

    /// 이어폰을 뽑거나 에어팟 배터리가 다 되면(듣던 장치가 사라짐) 스피커로 넘기지 않고 끈다.
    @Test func musicStopsOnlyWhenTheOutputDeviceGoesAway() {
        func change(_ reason: AVAudioSession.RouteChangeReason) -> [AnyHashable: Any] {
            [AVAudioSessionRouteChangeReasonKey: NSNumber(value: reason.rawValue)]
        }
        #expect(FocusMusic.outputWentAway(change(.oldDeviceUnavailable)))
        #expect(!FocusMusic.outputWentAway(change(.newDeviceAvailable)))   // 이어폰을 꽂음 → 그대로
        #expect(!FocusMusic.outputWentAway(change(.categoryChange)))       // 효과음↔음악 세션 전환
        #expect(!FocusMusic.outputWentAway(nil))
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
        for track in World.allCases.flatMap(\.focusMusicTracks) {
            #expect(FocusMusic.fileURL(for: track.file) != nil, "\(track.file).m4a 집중 음악이 앱 번들에 없다")
        }
    }

    // MARK: - 월드별 집중 음악 목록

    @Test func focusMusicTracksPerWorld() {
        // 첫 곡 = 예전부터 있던 곡(기본값이라 업데이트해도 듣던 곡이 그대로). 그 뒤로 PixelLab 곡 A/B.
        #expect(World.classic.focusMusicTracks.map(\.file) == [
            "music_focus_loop", "music_grass_wind_a", "music_grass_wind_b",
            "music_ocean_waves_a", "music_ocean_waves_b", "music_rain_a", "music_rain_b"])
        #expect(World.christmas.focusMusicTracks.map(\.file) == [
            "music_focus_loop_christmas", "music_fireplace_a", "music_fireplace_b",
            "music_snowy_wind_a", "music_snowy_wind_b", "music_sleigh_bells_a", "music_sleigh_bells_b"])
        // 크리스마스 곡은 기본 월드에서 고를 수 없다.
        let classic = Set(World.classic.focusMusicTracks.map(\.file))
        #expect(classic.isDisjoint(with: World.christmas.focusMusicTracks.map(\.file)))
        #expect(World.allCases.flatMap(\.focusMusicTracks).allSatisfy { !$0.title.isEmpty })
    }

    @Test func allMusicTracksShareOneFormat() throws {
        // FocusMusic은 플레이어 노드를 처음 곡의 형식으로 한 번만 잇는다 → 곡을 바꿔도 형식이 같아야 한다.
        let formats = try World.allCases.flatMap(\.focusMusicTracks).map { track in
            let url = try #require(FocusMusic.fileURL(for: track.file))
            let f = try AVAudioFile(forReading: url).processingFormat
            return "\(f.sampleRate)/\(f.channelCount)"
        }
        #expect(Set(formats).count == 1, "곡마다 형식이 다르다: \(formats)")
    }

    // MARK: - 고른 곡(월드마다 따로 저장)

    @Test func selectedTrackFallsBackToTheWorldsFirstTrack() {
        #expect(World.classic.focusMusicTrack(selected: nil).file == "music_focus_loop")
        #expect(World.classic.focusMusicTrack(selected: "music_rain_b").file == "music_rain_b")
        // 다른 월드 곡·없어진 곡·이상한 값 → 이 월드 첫 곡
        #expect(World.classic.focusMusicTrack(selected: "music_fireplace_a").file == "music_focus_loop")
        #expect(World.christmas.focusMusicTrack(selected: "music_rain_b").file == "music_focus_loop_christmas")
        #expect(World.christmas.focusMusicTrack(selected: "nope").file == "music_focus_loop_christmas")
    }

    @Test func eachWorldRemembersItsOwnTrack() {
        let keys = World.allCases.map(AppSettings.focusMusicTrackKey(for:))
        #expect(Set(keys).count == World.allCases.count)
        #expect(!keys.contains(AppSettings.focusMusicKey))   // 켜기/끄기 스위치와 다른 칸
    }

    // MARK: - 빠르기

    @Test func tempoOptionsAndDefault() {
        #expect(AppSettings.focusMusicTempos == [1.0, 0.9, 0.8])
        #expect(AppSettings.focusMusicTempoDefault == 1.0)
    }

    @Test func storedTempoSnapsToAnAllowedOption() {
        #expect(AppSettings.clampedFocusMusicTempo(0.9) == 0.9)
        #expect(AppSettings.clampedFocusMusicTempo(0.86) == 0.9)
        #expect(AppSettings.clampedFocusMusicTempo(0.5) == 0.8)
        #expect(AppSettings.clampedFocusMusicTempo(1.3) == 1.0)
        #expect(AppSettings.clampedFocusMusicTempo(.nan) == 1.0)
    }
}

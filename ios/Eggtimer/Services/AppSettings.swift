//
//  AppSettings.swift
//  Eggtimer
//
//  앱 환경Settings(@AppStorage) 키·기본값의 단일 소스. 뷰마다 키 문자열을 직접 쓰면
//  오타로 값이 갈라지므로(다른 UserDefaults 슬롯) 여기 상수로 통일한다.
//  화면 꺼짐 방지는 기존 `ScreenAwake.settingKey`를 그대로 재사용.
//

import Foundation

enum AppSettings {
    /// 로컬 알림(집중 종료/휴식 알림) 사용 여부. 기본 켜짐.
    static let notificationsKey = "notificationsEnabled"
    /// 진동(부화·진화·휴식 진입 햅틱) 사용 여부. 기본 켜짐.
    static let hapticsKey = "hapticsEnabled"

    /// 유저가 직접 정한 프로필 닉네임. 빈 문자열 = 미설정(ProfileName.fallback 표시).
    /// 값 다듬기·기본값 규칙은 `ProfileName`이 단일 출처다.
    static let displayNameKey = "profileDisplayName"

    /// 위 3개의 기본값(모두 true). @AppStorage 선언 시 기본값을 이 상수로 통일.
    static let defaultOn = true

    /// 효과음(알 금·부화·반짝임) 사용 여부. 기본 켬 — 아이폰 무음 스위치를 따르므로 조용히 하고 싶으면 스위치로 끈다.
    static let soundEffectsKey = "soundEffectsEnabled"
    static let soundEffectsDefault = true
    /// 집중 음악(집중 중에만 도는 잔잔한 루프) 사용 여부. 기본 끔 — 유저가 듣던 음악과 겹치므로 직접 켜게 한다.
    static let focusMusicKey = "focusMusicEnabled"
    static let focusMusicDefault = false

    /// 월드마다 고른 집중 음악(파일 이름). 값이 없거나 모르는 곡이면 그 월드 첫 곡(World.focusMusicTrack(selected:)).
    static func focusMusicTrackKey(for world: World) -> String { "focusMusicTrack.\(world.rawValue)" }

    /// 집중 음악 빠르기(재생 속도 배율, 음높이는 그대로). 홈 음악 메뉴의 Speed.
    static let focusMusicTempoKey = "focusMusicTempo"
    static let focusMusicTempos: [Double] = [1.0, 0.9, 0.8]
    static let focusMusicTempoDefault = 1.0

    /// 저장값을 고를 수 있는 빠르기 중 가장 가까운 값으로 맞춘다(옛 값·손상 대비).
    static func clampedFocusMusicTempo(_ raw: Double) -> Double {
        guard raw.isFinite else { return focusMusicTempoDefault }
        return focusMusicTempos.min { abs($0 - raw) < abs($1 - raw) } ?? focusMusicTempoDefault
    }
}

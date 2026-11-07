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
}

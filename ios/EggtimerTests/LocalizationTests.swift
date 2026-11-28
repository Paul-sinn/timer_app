//
//  LocalizationTests.swift
//  EggtimerTests
//
//  CJK 현지화(ko · ja · zh-Hans): 대사와 예전에 평문 String으로 넘기던 UI 문구가
//  String Catalog를 거쳐 각 언어로 풀리는지 검증한다.
//  LocalizedStringResource.locale을 바꾸면 그 언어의 .lproj에서 찾는다 → 시뮬 언어를 안 바꿔도 된다.
//

import Testing
import Foundation
@testable import Eggtimer

struct LocalizationTests {

    static let languages = ["ko", "ja", "zh-Hans"]

    private func resolve(_ resource: LocalizedStringResource, in lang: String) -> String {
        var r = resource
        r.locale = Locale(identifier: lang)
        return String(localized: r)
    }

    @Test func appBundleShipsCJKLocalizations() {
        let shipped = Set(Bundle.main.localizations)
        for lang in Self.languages {
            #expect(shipped.contains(lang), "\(lang).lproj 가 앱 번들에 없음")
        }
    }

    /// 모든 대사 줄은 영어 원문을 키로 카탈로그에서 조회된다 → 언어를 바꾸면 번역이 나온다.
    @Test(arguments: languages)
    func everyDialogueLineIsTranslated(lang: String) {
        for line in DialogueCatalog.all {
            let s = resolve(line.resource, in: lang)
            #expect(!s.isEmpty && s != line.text, "\(lang) 미번역 대사: \(line.text)")
        }
    }

    /// 영어 환경에선 원문 그대로(키 = 영어 원문, 기존 동작 유지).
    @Test func dialogueTextStaysEnglishInEnglish() {
        for line in DialogueCatalog.all {
            #expect(resolve(line.resource, in: "en") == line.text)
        }
    }

    /// 탭바 라벨은 예전에 평문 String이라 번역이 안 됐다.
    @Test(arguments: languages)
    func tabTitlesAreTranslated(lang: String) {
        for tab in RootTab.allCases {
            let s = resolve(tab.title, in: lang)
            #expect(!s.isEmpty && s != resolve(tab.title, in: "en"), "\(lang) 미번역 탭: \(tab)")
        }
    }

    /// 부화 확률 안내 카드의 pill 라벨(예전엔 평문 String)도 카탈로그에 번역이 있다.
    @Test(arguments: languages)
    func luckOddsPillLabelsAreTranslated(lang: String) {
        for key: LocalizedStringResource in ["Base", "Higher", "Best", "75 min+"] {
            let s = resolve(key, in: lang)
            #expect(!s.isEmpty && s != resolve(key, in: "en"), "\(lang) 미번역: \(key.key)")
        }
    }
}

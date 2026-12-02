//
//  DeepLinkTests.swift
//  EggtimerTests
//
//  앱 내 이벤트 "열기" 주소(hatcho://world/<월드>) 해석 규칙.
//

import Testing
import Foundation
@testable import Eggtimer

struct DeepLinkTests {

    private func world(_ string: String) -> World? {
        URL(string: string).flatMap(DeepLink.world(from:))
    }

    @Test func christmasEventLinkOpensTheChristmasWorld() {
        #expect(world("hatcho://world/christmas") == .christmas)
        #expect(world("hatcho://world/classic") == .classic)
    }

    /// 대소문자·끝 슬래시는 사람이 손으로 적다 틀리기 쉬워 너그럽게 받는다.
    @Test func linkIsForgivingAboutCaseAndTrailingSlash() {
        #expect(world("HATCHO://World/Christmas/") == .christmas)
    }

    @Test func otherLinksAreIgnored() {
        #expect(world("hatcho://") == nil)                          // 앱만 연다
        #expect(world("hatcho://world/summer") == nil)              // 없는 월드
        #expect(world("hatcho://shop/christmas") == nil)            // 다른 화면
        #expect(world("https://example.com/world/christmas") == nil) // 남의 주소
        #expect(world("com.googleusercontent.apps.x:/oauth") == nil) // 구글 로그인 콜백
    }
}

//
//  RootTabTests.swift
//  EggtimerTests
//
//  탭바 순서와 검수용 START_TAB 키. 상점(Shop)은 Collection 다음 3번째 탭.
//

import Testing
@testable import Eggtimer

@MainActor   // RootTab이 앱 타깃 기본 격리(MainActor)라 같은 격리에서 비교한다
struct RootTabTests {

    @Test func shopIsTheThirdTab() {
        #expect(RootTab.allCases == [.home, .collection, .shop, .progress, .myPage])
    }

    @Test func startTabKeyOpensEveryTab() {
        #expect(RootTab(envKey: "shop") == .shop)
        #expect(RootTab(envKey: "Shop") == .shop)
        #expect(RootTab(envKey: "mypage") == .myPage)
        #expect(RootTab(envKey: "bogus") == nil)
    }
}

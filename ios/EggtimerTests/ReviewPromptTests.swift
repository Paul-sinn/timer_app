//
//  ReviewPromptTests.swift
//  EggtimerTests
//
//  별점 요청 규칙: 누적 부화 3·10·30번째, 부화 연출이 끝난 뒤, 세션·연출·시트가 없을 때, 같은 앱 버전에선 한 번.
//

import Testing
@testable import Eggtimer

@MainActor
struct ReviewPromptTests {

    /// 기본값 = 요청해도 되는 상황. 각 테스트는 하나만 바꾼다.
    private func asks(hatchCount: Int = 3, version: String = "1.1", last: String = "",
                      sessionIdle: Bool = true, hatching: Bool = false,
                      sheetPresented: Bool = false, appActive: Bool = true) -> Bool {
        ReviewPrompt.shouldRequest(hatchCount: hatchCount, appVersion: version, lastRequestedVersion: last,
                                   sessionIdle: sessionIdle, hatching: hatching,
                                   sheetPresented: sheetPresented, appActive: appActive)
    }

    @Test func asksOnlyOnThe3rd10thAnd30thHatch() {
        #expect((0...100).filter { asks(hatchCount: $0) } == [3, 10, 30])
    }

    /// 같은 앱 버전에선 한 번. 버전이 바뀌면 다음 마일스톤에서 다시 묻는다.
    @Test func asksOncePerAppVersion() {
        #expect(!asks(version: "1.1", last: "1.1"))
        #expect(!asks(hatchCount: 10, version: "1.1", last: "1.1"))
        #expect(asks(hatchCount: 10, version: "1.2", last: "1.1"))
    }

    @Test func neverDuringFocusRevealOrSheet() {
        #expect(!asks(sessionIdle: false))     // 집중·일시정지·휴식(포모도로 다음 블록) 중
        #expect(!asks(hatching: true))         // 부화 연출(버스트·섬광) 중
        #expect(!asks(sheetPresented: true))   // 구매 화면·설정 등 시트 위
        #expect(!asks(appActive: false))       // 백그라운드로 나간 사이
    }

    /// 연출이 다 끝나고 1~2초 뒤.
    @Test func waitsOneToTwoSecondsAfterTheReveal() {
        #expect(ReviewPrompt.delayAfterReveal >= .seconds(1))
        #expect(ReviewPrompt.delayAfterReveal <= .seconds(2))
    }
}

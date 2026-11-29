//
//  ReviewPromptTests.swift
//  EggtimerTests
//
//  별점 요청 규칙: 누적 부화 3·10·30번째를 지난 뒤 처음 오는 조용한 순간(집중·휴식·부화 연출·시트가 아닐 때).
//  마일스톤마다 한 번 · 같은 앱 버전에선 한 번.
//

import Testing
@testable import Eggtimer

@MainActor
struct ReviewPromptTests {

    /// 기본값 = 처음 묻는 조용한 순간. 각 테스트는 필요한 것만 바꾼다.
    private func milestone(hatchCount: Int = 3, lastMilestone: Int = 0,
                           version: String = "1.1", lastVersion: String = "",
                           sessionIdle: Bool = true, hatching: Bool = false,
                           sheetPresented: Bool = false, appActive: Bool = true) -> Int? {
        ReviewPrompt.milestoneToRequest(hatchCount: hatchCount, lastMilestone: lastMilestone,
                                        appVersion: version, lastVersion: lastVersion,
                                        sessionIdle: sessionIdle, hatching: hatching,
                                        sheetPresented: sheetPresented, appActive: appActive)
    }

    /// 3번째 부화 전엔 묻지 않는다. 지난 뒤엔 그때까지 지나온 가장 큰 마일스톤으로 묻는다.
    @Test func asksAfterPassingAMilestone() {
        #expect(milestone(hatchCount: 0) == nil)
        #expect(milestone(hatchCount: 2) == nil)
        #expect(milestone(hatchCount: 3) == 3)
        #expect(milestone(hatchCount: 5) == 3)     // 3번째에 못 물었으면(포모도로 다음 블록 등) 다음 조용한 순간에
        #expect(milestone(hatchCount: 12) == 10)   // 업데이트 전에 이미 많이 깐 유저
        #expect(milestone(hatchCount: 500) == 30)
    }

    /// 포모도로: 3번째 부화 직후엔 다음 블록이 바로 시작돼 못 묻고, 세션을 멈춰 쉬는 상태가 되면 묻는다.
    @Test func pomodoroAsksWhenTheSessionEnds() {
        #expect(milestone(hatchCount: 3, sessionIdle: false) == nil)
        #expect(milestone(hatchCount: 3, sessionIdle: true) == 3)
    }

    /// 이미 물은 마일스톤은 다시 묻지 않는다 — 새 마일스톤을 지나야 다음 버전에서 묻는다.
    @Test func eachMilestoneAsksOnce() {
        #expect(milestone(hatchCount: 9, lastMilestone: 3, version: "1.2", lastVersion: "1.1") == nil)
        #expect(milestone(hatchCount: 10, lastMilestone: 3, version: "1.2", lastVersion: "1.1") == 10)
        #expect(milestone(hatchCount: 31, lastMilestone: 10, version: "1.3", lastVersion: "1.2") == 30)
        #expect(milestone(hatchCount: 999, lastMilestone: 30, version: "2.0", lastVersion: "1.3") == nil)
    }

    /// 같은 앱 버전에선 새 마일스톤을 지나도 한 번뿐.
    @Test func asksOncePerAppVersion() {
        #expect(milestone(hatchCount: 10, lastMilestone: 3, version: "1.1", lastVersion: "1.1") == nil)
    }

    @Test func neverDuringFocusRevealOrSheet() {
        #expect(milestone(sessionIdle: false) == nil)     // 집중·일시정지·휴식 중
        #expect(milestone(hatching: true) == nil)         // 부화 연출(버스트·섬광) 중
        #expect(milestone(sheetPresented: true) == nil)   // 구매 화면·설정 등 시트 위
        #expect(milestone(appActive: false) == nil)       // 백그라운드로 나간 사이
    }

    /// 조용해지고 1~2초 뒤.
    @Test func waitsOneToTwoSeconds() {
        #expect(ReviewPrompt.delay >= .seconds(1))
        #expect(ReviewPrompt.delay <= .seconds(2))
    }
}

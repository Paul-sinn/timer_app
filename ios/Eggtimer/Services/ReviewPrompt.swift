//
//  ReviewPrompt.swift
//  Eggtimer
//
//  별점 요청(SwiftUI `requestReview`)을 해도 되는지 정하는 순수 규칙. 기분 좋은 순간에만:
//  누적 부화 3·10·30번째 · 부화 연출이 다 끝난 뒤 · 세션·연출·시트가 없을 때 · 같은 앱 버전에선 한 번.
//  실제로 창이 뜰지는 애플이 정한다(1년에 3번까지) — 여기선 "요청해도 되는가"만 판정한다.
//

import Foundation

enum ReviewPrompt {
    /// 요청하는 누적 부화 횟수.
    static let hatchMilestones: Set<Int> = [3, 10, 30]
    /// 마지막으로 요청한 앱 버전(CFBundleShortVersionString) 저장 키.
    static let lastVersionKey = "review.lastRequestedVersion"
    /// 부화 섬광이 다 꺼진 뒤 기다리는 시간.
    static let delayAfterReveal: Duration = .milliseconds(1500)

    static func shouldRequest(hatchCount: Int, appVersion: String, lastRequestedVersion: String,
                              sessionIdle: Bool, hatching: Bool, sheetPresented: Bool, appActive: Bool) -> Bool {
        hatchMilestones.contains(hatchCount) && appVersion != lastRequestedVersion
            && sessionIdle && !hatching && !sheetPresented && appActive
    }
}

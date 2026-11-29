//
//  ReviewPrompt.swift
//  Eggtimer
//
//  별점 요청(SwiftUI `requestReview`)을 해도 되는지 정하는 순수 규칙. 기분 좋은 순간에만:
//  누적 부화 3·10·30번째를 **지난 뒤 처음 오는 조용한 순간**(집중·휴식·부화 연출·시트가 아닐 때).
//  포모도로는 부화 직후 다음 블록이 바로 시작돼서, "딱 3번째"만 보면 영영 못 묻는다.
//  마일스톤마다 한 번 · 같은 앱 버전에선 한 번. 실제로 창이 뜰지는 애플이 정한다(1년에 3번까지).
//

import Foundation

enum ReviewPrompt {
    /// 요청하는 누적 부화 횟수(오름차순).
    static let hatchMilestones = [3, 10, 30]
    /// 마지막으로 요청한 앱 버전(CFBundleShortVersionString) 저장 키.
    static let lastVersionKey = "review.lastRequestedVersion"
    /// 마지막으로 요청한 마일스톤 저장 키(0 = 아직 없음).
    static let lastMilestoneKey = "review.lastRequestedMilestone"
    /// 조용해진 뒤(부화 섬광이 꺼지거나 세션이 끝난 뒤) 기다리는 시간.
    static let delay: Duration = .milliseconds(1500)

    /// 지금 요청할 마일스톤(요청하면 이 값을 저장한다). nil = 묻지 않는다.
    static func milestoneToRequest(hatchCount: Int, lastMilestone: Int,
                                   appVersion: String, lastVersion: String,
                                   sessionIdle: Bool, hatching: Bool,
                                   sheetPresented: Bool, appActive: Bool) -> Int? {
        guard let reached = hatchMilestones.last(where: { $0 <= hatchCount }), reached > lastMilestone,
              appVersion != lastVersion,
              sessionIdle, !hatching, !sheetPresented, appActive else { return nil }
        return reached
    }
}

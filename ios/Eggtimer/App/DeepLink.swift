//
//  DeepLink.swift
//  Eggtimer
//
//  앱을 여는 주소(커스텀 URL 스킴 `hatcho`) 해석. 앱 내 이벤트 카드의 "열기"가 이 주소를 쓴다.
//  hatcho://world/christmas → 홈에서 그 월드로 가자는 요청(안 샀으면 구매 화면, 샀으면 전환 — 상점 탭과 같은 흐름).
//  스킴 등록은 Xcode 타깃 Info → URL Types(`hatcho`).
//

import Foundation

enum DeepLink {
    static let scheme = "hatcho"

    /// `hatcho://world/<World.rawValue>`면 그 월드, 아니면 nil(앱만 열린다).
    static func world(from url: URL) -> World? {
        guard url.scheme?.lowercased() == scheme, url.host()?.lowercased() == "world" else { return nil }
        let name = url.pathComponents.filter { $0 != "/" }.first?.lowercased() ?? ""
        return World(rawValue: name)
    }
}

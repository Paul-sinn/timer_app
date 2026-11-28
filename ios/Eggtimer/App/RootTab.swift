//
//  RootTab.swift
//  Eggtimer
//
//  하단 탭바 5개 정의. 디자인 의도는 Lucide 아이콘이지만 SwiftUI에서는
//  대응되는 SF Symbol로 매핑한다(UI_GUIDE.md 탭바: Home/Collection/Shop/Progress/Profile).
//

import Foundation

enum RootTab: CaseIterable, Identifiable {
    case home
    case collection
    case shop         // 1.1: 유료 월드 팩 목록(구매 화면 입구)
    case progress
    case myPage

    var id: Self { self }

    /// 검수용 환경변수(START_TAB) 키 → 탭 매핑.
    init?(envKey: String?) {
        switch envKey?.lowercased() {
        case "home":       self = .home
        case "collection": self = .collection
        case "shop":       self = .shop
        case "progress":   self = .progress
        case "mypage":     self = .myPage
        default:           return nil
        }
    }

    /// 탭바 라벨(카탈로그 키 = 영문).
    var title: LocalizedStringResource {
        switch self {
        case .home:       return "Home"
        case .collection: return "Collection"
        case .shop:       return "Shop"
        case .progress:   return "Progress"
        case .myPage:     return "Profile"   // 1.1: "MyPage"는 한국식 표현이라 영어권에 맞게 바꿈
        }
    }

    /// Lucide → SF Symbol 매핑.
    var systemImage: String {
        switch self {
        case .home:       return "house.fill"           // Lucide home
        case .collection: return "square.grid.2x2.fill" // Lucide library/grid
        case .shop:       return "bag.fill"             // Lucide shopping-bag
        case .progress:   return "chart.bar.fill"       // Lucide bar-chart
        case .myPage:     return "person.fill"          // Lucide user
        }
    }
}

//
//  HatchFlashColorTests.swift
//  EggtimerTests
//
//  부화 섬광 색이 등급을 미리 알려주는지 검증한다(가챠 리빌 문법: 빛 색 → 캐릭터 등장).
//  흔한 등급은 기존 앰버를 그대로 써서 대부분의 부화 연출은 바뀌지 않는다.
//

import Testing
import SwiftUI
@testable import Eggtimer

@MainActor
struct HatchFlashColorTests {

    @Test func commonHatchesKeepTheOriginalAmber() {
        #expect(AppColor.hatchFlashEdge(for: .common) == AppColor.hatchFlashEdge)
        #expect(AppColor.hatchFlashEdge(for: .uncommon) == AppColor.hatchFlashEdge)
    }

    @Test func rareAndLegendaryGetTheirOwnLight() {
        let common = AppColor.hatchFlashEdge(for: .common)
        let rare = AppColor.hatchFlashEdge(for: .rare)
        let legendary = AppColor.hatchFlashEdge(for: .legendary)
        #expect(rare != common)
        #expect(legendary != common)
        #expect(legendary != rare)
    }
}

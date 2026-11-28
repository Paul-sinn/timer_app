//
//  ProAccessTests.swift
//  EggtimerTests
//
//  유료 콘텐츠 게이트 검증: 월드 팩 보유(StoreKit 결과 반영·마지막 값으로 시작), 복원 결과 판정,
//  DEBUG 검수 토글 영속. 격리된 suite로 표준 defaults 오염 방지.
//

import Testing
import Foundation
import StoreKit
@testable import Eggtimer

@MainActor
struct ProAccessTests {

    /// 매 테스트 격리용 임시 UserDefaults(표준 슬롯 오염 금지).
    private func freshDefaults() -> UserDefaults {
        let suite = "test.pro.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func defaultsToLocked() {
        let pro = ProAccess(defaults: freshDefaults())
        #expect(pro.isPro == false)   // 결제 없음 → 잠금
    }

    @Test func freeWorldIsAlwaysOwned() {
        #expect(ProAccess(defaults: freshDefaults()).owns(.classic))
    }

    @Test func paidWorldFollowsEntitlements() {
        let pro = ProAccess(defaults: freshDefaults())
        #expect(pro.owns(.christmas) == false)
        pro.applyEntitlements([World.christmas.productID!])
        #expect(pro.owns(.christmas))
        pro.applyEntitlements([])          // 환불되면 빠진다
        #expect(pro.owns(.christmas) == false)
    }

    /// 다시 켜면 StoreKit 확인(`start()`)이 끝나기 전에도 마지막으로 확인한 보유 상태로 시작한다
    /// → 구매자에게 클래식 월드·기본 테마가 잠깐 보이거나 클래식 알이 부화하지 않는다.
    @Test func relaunchStartsFromLastKnownEntitlements() {
        let defaults = freshDefaults()
        ProAccess(defaults: defaults).applyEntitlements([World.christmas.productID!])
        let relaunched = ProAccess(defaults: defaults)
        #expect(relaunched.owns(.christmas))
    }

    /// 새 StoreKit 결과가 저장값을 덮어쓴다 — 환불로 빠진 상품은 다음 실행에도 없다.
    @Test func newEntitlementsOverwriteSavedOnesIncludingRefunds() {
        let defaults = freshDefaults()
        ProAccess(defaults: defaults).applyEntitlements([World.christmas.productID!])
        let relaunched = ProAccess(defaults: defaults)
        relaunched.applyEntitlements([])   // 환불
        #expect(relaunched.owns(.christmas) == false)
        #expect(ProAccess(defaults: defaults).owns(.christmas) == false)
    }

    /// 복원: 보유가 확인되면 성공. 아니면 취소 = 조용히, 그 외 오류 = 실패, 오류 없음 = 진짜 없음.
    @Test func restoreOutcomeSeparatesCancelAndFailureFromNothingFound() {
        let offline = StoreKitError.networkError(URLError(.notConnectedToInternet))
        #expect(ProAccess.restoreOutcome(owned: true, syncError: nil) == .restored)
        #expect(ProAccess.restoreOutcome(owned: true, syncError: offline) == .restored)
        #expect(ProAccess.restoreOutcome(owned: false, syncError: nil) == .nothingToRestore)
        #expect(ProAccess.restoreOutcome(owned: false, syncError: StoreKitError.userCancelled) == .cancelled)
        #expect(ProAccess.restoreOutcome(owned: false, syncError: offline) == .failed)
        #expect(ProAccess.restoreOutcome(owned: false, syncError: StoreKitError.notAvailableInStorefront) == .failed)
    }

    #if DEBUG
    @Test func debugToggleUnlocksEveryWorld() {
        let pro = ProAccess(defaults: freshDefaults())
        pro.setDebugPro(true)
        for world in World.allCases { #expect(pro.owns(world)) }
    }

    @Test func debugToggleUnlocksAndPersists() {
        let defaults = freshDefaults()
        let pro = ProAccess(defaults: defaults)
        pro.setDebugPro(true)
        #expect(pro.isPro == true)

        // 같은 defaults로 재생성해도 해제 상태 유지(영속).
        let restored = ProAccess(defaults: defaults)
        #expect(restored.isPro == true)

        pro.setDebugPro(false)
        #expect(pro.isPro == false)
    }
    #endif
}

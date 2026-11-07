//
//  PixelCornerShapeTests.swift
//  EggtimerTests
//
//  버튼의 계단 모서리(픽셀 모서리) 모양 검증. 둥근 모서리 대신 2칸 계단으로 깎는다.
//

import Testing
import SwiftUI
@testable import Eggtimer

@MainActor
struct PixelCornerShapeTests {
    let rect = CGRect(x: 0, y: 0, width: 200, height: 48)
    let p: CGFloat = 3

    @Test func fillsTheWholeRectExceptTheCorners() {
        let path = PixelCornerShape(pixel: p).path(in: rect)
        #expect(path.boundingRect == rect)                          // 버튼 크기는 그대로
        #expect(path.contains(CGPoint(x: 100, y: 24)))              // 가운데는 채워짐
        #expect(path.contains(CGPoint(x: 100, y: 0.5)))             // 윗변 가운데도 채워짐
    }

    @Test func cornersAreCutAsTwoSteps() {
        let path = PixelCornerShape(pixel: p).path(in: rect)
        // 맨 바깥 칸(한 픽셀 × 한 픽셀)은 비고
        #expect(!path.contains(CGPoint(x: 0.5, y: 0.5)))
        #expect(!path.contains(CGPoint(x: 199.5, y: 47.5)))
        // 첫 계단: 위에서 둘째 줄은 한 칸만 들어가 있고
        #expect(!path.contains(CGPoint(x: p * 0.5, y: p * 1.5)))
        #expect(path.contains(CGPoint(x: p * 1.5, y: p * 1.5)))
        // 셋째 줄부터는 꽉 찬다
        #expect(path.contains(CGPoint(x: p * 0.5, y: p * 2.5)))
    }
}

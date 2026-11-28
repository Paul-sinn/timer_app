//
//  AlphaTrimTests.swift
//  EggtimerTests
//
//  투명 여백 자르기(구매 화면 실루엣·공개 그림을 칸에 맞춰 키우기). 좌표 원점 = 왼쪽 위(CGImage.cropping과 같은 기준).
//

import Testing
import CoreGraphics
import Foundation
@testable import Eggtimer

@MainActor   // AlphaTrim이 앱 타깃 기본 격리(MainActor)라 같은 격리에서 부른다
struct AlphaTrimTests {

    /// w×h RGBA 그림. `opaque` 픽셀만 불투명(행 0 = 맨 위).
    private func image(_ w: Int, _ h: Int, opaque: [(x: Int, y: Int)]) -> CGImage {
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        for p in opaque {
            let i = (p.y * w + p.x) * 4
            bytes[i] = 255
            bytes[i + 3] = 255
        }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: CGDataProvider(data: Data(bytes) as CFData)!,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    @Test func boundsHugOpaquePixelsInsideTransparentMargin() {
        // 6×5 캔버스, 불투명 (1,2)·(3,3) → x 1…3, y 2…3
        let img = image(6, 5, opaque: [(1, 2), (3, 3)])
        #expect(AlphaTrim.opaqueBounds(of: img) == CGRect(x: 1, y: 2, width: 3, height: 2))
    }

    @Test func boundsOfFullyOpaqueImageIsTheWholeCanvas() {
        let all = (0..<3).flatMap { y in (0..<2).map { x in (x: x, y: y) } }
        #expect(AlphaTrim.opaqueBounds(of: image(2, 3, opaque: all)) == CGRect(x: 0, y: 0, width: 2, height: 3))
    }

    @Test func fullyTransparentImageHasNoBounds() {
        #expect(AlphaTrim.opaqueBounds(of: image(4, 4, opaque: [])) == nil)
    }
}

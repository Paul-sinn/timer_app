//
//  PixelCornerShape.swift
//  Eggtimer
//
//  둥근 모서리 대신 2칸 계단으로 깎은 사각형. 픽셀 게임 버튼처럼 보이게 한다.
//
//    ..####..      ← 맨 윗줄은 2칸 들어감
//    .######.      ← 둘째 줄은 1칸
//    ########      ← 그다음부터 꽉 참
//

import SwiftUI

struct PixelCornerShape: InsettableShape {
    /// 계단 한 칸 크기(pt).
    var pixel: CGFloat = AppSpacing.pixelStep
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let p = min(pixel, r.width / 4, r.height / 4)   // 아주 작은 뷰에서 모서리가 서로 겹치지 않게
        let (x0, y0, x1, y1) = (r.minX, r.minY, r.maxX, r.maxY)
        var path = Path()
        path.addLines([
            // 위 → 오른쪽 위 계단
            CGPoint(x: x0 + 2 * p, y: y0), CGPoint(x: x1 - 2 * p, y: y0),
            CGPoint(x: x1 - 2 * p, y: y0 + p), CGPoint(x: x1 - p, y: y0 + p),
            CGPoint(x: x1 - p, y: y0 + 2 * p), CGPoint(x: x1, y: y0 + 2 * p),
            // 오른쪽 → 오른쪽 아래 계단
            CGPoint(x: x1, y: y1 - 2 * p), CGPoint(x: x1 - p, y: y1 - 2 * p),
            CGPoint(x: x1 - p, y: y1 - p), CGPoint(x: x1 - 2 * p, y: y1 - p),
            CGPoint(x: x1 - 2 * p, y: y1),
            // 아래 → 왼쪽 아래 계단
            CGPoint(x: x0 + 2 * p, y: y1), CGPoint(x: x0 + 2 * p, y: y1 - p),
            CGPoint(x: x0 + p, y: y1 - p), CGPoint(x: x0 + p, y: y1 - 2 * p),
            CGPoint(x: x0, y: y1 - 2 * p),
            // 왼쪽 → 왼쪽 위 계단
            CGPoint(x: x0, y: y0 + 2 * p), CGPoint(x: x0 + p, y: y0 + 2 * p),
            CGPoint(x: x0 + p, y: y0 + p), CGPoint(x: x0 + 2 * p, y: y0 + p),
        ])
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> PixelCornerShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

//
//  AlphaTrim.swift
//  Eggtimer
//
//  캐릭터 에셋의 투명 여백을 잘라 낸다. 단계 아트는 한 캐릭터의 6프레임이 3단계용 큰 공통 캔버스를 쓰므로
//  (CreatureArtTests) 1단계 그림을 캔버스째 작은 칸에 넣으면 몸이 칸의 1/3 남짓으로 줄어든다.
//  구매 화면 72pt 칸처럼 "그림만 꽉 차게" 보여야 하는 자리에서만 쓴다(도감·홈은 캔버스 기준 그대로).
//

import SwiftUI
import UIKit

enum AlphaTrim {
    /// 알파가 0이 아닌 픽셀을 모두 감싸는 최소 사각형(픽셀, 원점 = 왼쪽 위 = `CGImage.cropping` 기준). 전부 투명하면 nil.
    static func opaqueBounds(of image: CGImage) -> CGRect? {
        let w = image.width, h = image.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h,
                                          bitsPerComponent: 8, bytesPerRow: w * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))   // 버퍼 행 0 = 그림 맨 위
            return true
        }
        guard drawn else { return nil }
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            for x in 0..<w where pixels[(y * w + x) * 4 + 3] > 0 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    /// 자른 그림 캐시(에셋 이름별). 한 번 계산하면 다시 열 때 픽셀을 또 훑지 않는다.
    private static var cache: [String: UIImage] = [:]

    /// 투명 여백을 뺀 에셋. 못 자르면(에셋 없음·벡터·전부 투명) 원래 에셋 그대로.
    static func image(_ name: String) -> Image {
        if let cached = cache[name] { return Image(uiImage: cached) }
        guard let source = UIImage(named: name), let cg = source.cgImage,
              let bounds = opaqueBounds(of: cg), let cropped = cg.cropping(to: bounds)
        else { return Image(name) }
        let trimmed = UIImage(cgImage: cropped, scale: source.scale, orientation: .up)
        cache[name] = trimmed
        return Image(uiImage: trimmed)
    }
}

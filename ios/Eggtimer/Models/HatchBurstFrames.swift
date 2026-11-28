//
//  HatchBurstFrames.swift
//  Eggtimer
//
//  PNG 프레임으로 그리는 부화 순간 연출(크리스마스 선물상자). 기본 월드는 알 폭발 영상이라 nil.
//  어느 월드가 무엇을 쓰는지는 `World.hatchBurst`가 정한다 — 화면은 월드 이름으로 분기하지 않는다.
//

import CoreGraphics

struct HatchBurstFrames: Equatable, Sendable {
    struct Frame: Equatable, Sendable {
        let name: String
        let duration: Double
    }

    let frames: [Frame]
    /// 뚜껑이 터지는 프레임(0부터). 이 프레임이 시작하는 시각이 HatchReveal.impact와 같아야
    /// 햅틱·"팡" 소리·화면 흔들림·섬광이 그림과 함께 터진다(HatchBurstFramesTests).
    let impactFrame: Int

    var impactTime: Double { frames.prefix(impactFrame).reduce(0) { $0 + $1.duration } }
    var totalDuration: Double { frames.reduce(0) { $0 + $1.duration } }

    /// 버스트 캔버스를 그릇과 같은 배율로 그릴 크기. 그릇 캔버스를 `height`로 그리므로 배율 = height / 그릇 높이.
    /// 버스트 캔버스는 그릇 캔버스를 사방으로 같은 만큼 늘린 것이라(make_christmas_assets.py) 가운데만 맞추면 된다.
    static func displaySize(frame: CGSize, vessel: CGSize, height: CGFloat) -> CGSize {
        guard vessel.height > 0 else { return CGSize(width: height, height: height) }
        let k = height / vessel.height
        return CGSize(width: frame.width * k, height: frame.height * k)
    }
}

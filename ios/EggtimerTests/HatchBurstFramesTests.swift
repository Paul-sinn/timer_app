//
//  HatchBurstFramesTests.swift
//  EggtimerTests
//
//  월드별 부화 순간 연출: 기본 = 알 폭발 영상, 크리스마스 = 선물상자 7프레임.
//  프레임 그림이 번들에 있는지, 시각이 부화 리빌 타임라인(햅틱·소리·섬광)과 맞는지,
//  큰 캔버스를 그릇과 같은 배율로 그리는지 검사한다.
//

import Testing
import Foundation
import UIKit
@testable import Eggtimer

@MainActor
struct HatchBurstFramesTests {

    @Test func classicKeepsTheEggVideo() {
        #expect(World.classic.hatchBurst == nil)
    }

    @Test func christmasBurstFramesAreBundledOnOneCanvasAroundTheVessel() throws {
        let burst = try #require(World.christmas.hatchBurst)
        #expect(burst.frames.map(\.name) == (1...7).map { "giftbox_burst_\($0)" })
        let vesselName = try #require(World.christmas.vesselStageAssets.last)
        let vessel = try #require(UIImage(named: vesselName))
        var sizes: [CGSize] = []
        for frame in burst.frames {
            let image = try #require(UIImage(named: frame.name), "\(frame.name) 그림이 번들에 없다")
            sizes.append(image.size)
        }
        #expect(sizes.allSatisfy { $0 == sizes[0] }, "프레임마다 캔버스가 다르면 전환 때 튄다: \(sizes)")
        // 그릇 캔버스를 사방으로 같은 만큼 늘린 캔버스 → 가운데만 맞추면 상자가 그릇 자리 그대로다.
        let extraW = sizes[0].width - vessel.size.width, extraH = sizes[0].height - vessel.size.height
        #expect(extraW >= 0 && extraH >= 0)
        #expect(extraW.truncatingRemainder(dividingBy: 2) == 0 && extraH.truncatingRemainder(dividingBy: 2) == 0)
    }

    @Test func christmasBurstFollowsTheRevealTimeline() throws {
        let burst = try #require(World.christmas.hatchBurst)
        #expect(burst.frames.allSatisfy { $0.duration > 0 })
        // 뚜껑이 터지는 프레임이 시작하는 순간 = 햅틱 "쾅"·"팡" 소리·화면 흔들림·섬광(HatchReveal.impact).
        #expect(abs(burst.impactTime - HatchReveal.impact) < 0.001)
        // 캐릭터가 나오기(creatureEntry) 전에 끝난다 — 남은 시간은 마지막(거의 빈) 프레임이 머문다.
        #expect(burst.totalDuration <= HatchReveal.creatureEntry)
    }

    @Test func burstDurationFollowsTheWorld() throws {
        let burst = try #require(World.christmas.hatchBurst)
        #expect(HatchBurstView.totalDuration(for: .christmas) == burst.totalDuration)
        #expect(HatchBurstView.totalDuration(for: .classic) == HatchBurstView.totalDuration)   // 알 영상 그대로
    }

    @Test func burstCanvasIsDrawnAtTheVesselScale() {
        // 그릇 566px 캔버스를 283pt로 그리면 0.5배 → 638×582 버스트 캔버스는 319×291pt.
        let size = HatchBurstFrames.displaySize(frame: CGSize(width: 638, height: 582),
                                                vessel: CGSize(width: 590, height: 566), height: 283)
        #expect(abs(size.width - 319) < 0.001)
        #expect(abs(size.height - 291) < 0.001)
    }
}

//
//  MusicPreviewTests.swift
//  EggtimerTests
//
//  구매 화면 집중 음악 미리 듣기 규칙: 한 번에 한 곡, 15초(끝 1초 페이드아웃), 같은 곡을 다시 누르면 멈춤,
//  미리 듣는 동안 집중 음악은 멈췄다가 끝나면 되돌린다(두 곡 겹침 금지).
//  실제 소리 대신 가짜 출력·가짜 집중 음악·바로 끝나는 sleep으로 순서만 검사한다.
//

import Testing
import Foundation
@testable import Eggtimer

@MainActor
private final class FakeOutput: PreviewOutput {
    var events: [String] = []
    var missing: Set<String> = []
    func play(_ track: String) -> Bool {
        guard !missing.contains(track) else { return false }
        events.append("play \(track)")
        return true
    }
    func fadeOut(over seconds: Double) { events.append("fade \(seconds)") }
    func stop() { events.append("stop") }
}

@MainActor
private final class FakeBackground: PausableMusic {
    var events: [String] = []
    func suspend() { events.append("suspend") }
    func resume() { events.append("resume") }
}

@MainActor
private final class SleepLog {
    var durations: [Duration] = []
    func record(_ d: Duration) { durations.append(d) }
}

@MainActor
struct MusicPreviewTests {

    private let out = FakeOutput()
    private let bg = FakeBackground()
    private let log = SleepLog()

    /// 타이머가 바로 끝나지 않게(수동 테스트용) 영원히 기다리는 sleep.
    private func preview(instant: Bool = false) -> MusicPreview {
        let log = self.log
        return MusicPreview(output: out, background: bg, sleep: { d in
            await log.record(d)
            if !instant { try await Task.sleep(for: .seconds(3600)) }
        })
    }

    @Test func tapPlaysThenSameTapStops() {
        let p = preview()
        p.toggle("music_box")
        #expect(p.current == "music_box")
        p.toggle("music_box")
        #expect(p.current == nil)
        #expect(out.events == ["play music_box", "stop"])
        #expect(bg.events == ["suspend", "resume"])
    }

    /// 다른 곡을 누르면 앞 곡을 끊고 새 곡. 집중 음악은 그 사이에 되살리지 않는다.
    @Test func otherTrackReplacesWithoutResumingFocusMusic() {
        let p = preview()
        p.toggle("a")
        p.toggle("b")
        #expect(p.current == "b")
        #expect(out.events == ["play a", "stop", "play b"])
        #expect(bg.events == ["suspend"])
    }

    /// 시트 닫힘·구매 때 부르는 stop(). 안 틀고 있을 땐 아무것도 건드리지 않는다.
    @Test func stopIsSafeWhenIdle() {
        let p = preview()
        p.stop()
        #expect(out.events.isEmpty && bg.events.isEmpty)
    }

    @Test func fifteenSecondsWithOneSecondFadeThenStops() async {
        let p = preview(instant: true)
        p.toggle("music_box")
        await p.timer?.value
        #expect(log.durations == [.seconds(14), .seconds(1)])
        #expect(out.events == ["play music_box", "fade 1.0", "stop"])
        #expect(bg.events == ["suspend", "resume"])
        #expect(p.current == nil)
    }

    /// 앞 곡의 타이머가 새 곡을 끊으면 안 된다.
    @Test func oldTimerDoesNotStopTheNewTrack() async {
        let p = preview()
        p.toggle("a")
        let old = p.timer
        p.toggle("b")
        await old?.value
        #expect(p.current == "b")
        #expect(!out.events.contains("fade 1.0"))
    }

    /// 파일이 없으면 조용히 실패하고 집중 음악은 원래대로.
    @Test func missingFileLeavesFocusMusicAsItWas() {
        out.missing = ["gone"]
        let p = preview()
        p.toggle("gone")
        #expect(p.current == nil)
        #expect(bg.events == ["suspend", "resume"])
    }
}

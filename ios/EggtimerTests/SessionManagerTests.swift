//
//  SessionManagerTests.swift
//  EggtimerTests
//
//  집중 세션 상태머신·타임스탬프 재계산 검증(주입형 시계로 결정적 테스트).
//

import Testing
import Foundation
@testable import Eggtimer

@MainActor
private final class ClockBox {
    var now = Date(timeIntervalSince1970: 1_000_000)
    func advance(_ seconds: Int) { now = now.addingTimeInterval(TimeInterval(seconds)) }
}

/// withObservationTracking의 onChange(@Sendable)에서 켜는 플래그. 테스트는 한 스레드라 잠금 불필요.
private nonisolated final class ChangeFlag: @unchecked Sendable {
    var hit = false
}

@MainActor
struct SessionManagerTests {

    private func make(planned: Int, _ clock: ClockBox) -> SessionManager {
        SessionManager(plannedSeconds: planned, clock: { clock.now }, persists: false)
    }

    @Test func startsIdle() {
        let m = make(planned: 100, ClockBox())
        #expect(m.isIdle)
        #expect(m.phase == nil)
        #expect(m.remainingSeconds == 100)
    }

    @Test func countsDownAndCompletes() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        #expect(m.isRunning)

        clock.advance(60); m.recompute()
        #expect(m.activeSecondsLive == 60)
        #expect(m.remainingSeconds == 40)
        #expect(!m.isCompleted)

        clock.advance(40); m.recompute()
        #expect(m.isCompleted)
        #expect(m.activeSecondsLive == 100)
        #expect(m.remainingSeconds == 0)
        #expect(m.progress == 1.0)
    }

    @Test func pauseStopsAccumulation() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(30); m.recompute()
        m.pause()
        #expect(m.isPaused)

        clock.advance(500); m.recompute()   // 일시정지 동안 시간이 흘러도 누적 안 됨
        #expect(m.activeSecondsLive == 30)
        #expect(m.remainingSeconds == 70)
    }

    @Test func resumeContinuesFromAccumulated() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(30); m.recompute()
        m.pause()
        clock.advance(1000)                  // 멈춰 있던 시간
        m.resume()
        clock.advance(20); m.recompute()
        #expect(m.activeSecondsLive == 50)   // 30 + 20
        #expect(!m.isCompleted)
    }

    @Test func stopResetsToIdle() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(40); m.recompute()
        m.stop()
        #expect(m.isIdle)
        #expect(m.session == nil)
        #expect(m.activeSecondsLive == 0)
    }

    /// 부화 연출 중(.completed) 월드 전환·새 알 받기가 stop()을 불러도, 이미 완료로 기록된 세션을
    /// 미완료 사본으로 한 번 더 남기지 않는다(집중 기록 중복 회귀).
    @Test func stopAfterCompletionDoesNotRecordTwice() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        var records: [Bool] = []
        m.onSessionEnd = { records.append($0.completed) }
        m.start()
        clock.advance(100); m.recompute()
        #expect(m.isCompleted)
        m.stop()
        #expect(records == [true])
        #expect(m.isIdle)
    }

    @Test func pomodoroStopDuringRewardDoesNotRecordTwice() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        var records: [Bool] = []
        m.onSessionEnd = { records.append($0.completed) }
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // → 휴식
        clock.advance(PomodoroConfig.breakLength + 1); m.recompute()     // 휴식 종료 → 보상(.completed)
        #expect(m.isCompleted)
        m.stop()
        #expect(records == [true])
    }

    @Test func backgroundAutoPausesAndDoesNotCount() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(40); m.recompute()      // 40초 집중
        m.handleBackground()                  // 앱 나감 → 자동 일시정지(누적 고정)
        clock.advance(600)                     // 백그라운드 장기 체류(전화/메신저)
        m.handleForeground()                  // 복귀
        #expect(!m.isCompleted)               // 백그라운드 시간은 카운트 안 됨 → 미완료
        #expect(m.activeSecondsLive == 40)    // 40초에서 정지
        #expect(m.isRunning)                  // 복귀 시 자동 재개
    }

    @Test func resumesFocusAfterForeground() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(40); m.recompute()
        m.handleBackground()
        clock.advance(600)
        m.handleForeground()                  // 재개
        clock.advance(30); m.recompute()      // 이어서 30초 더
        #expect(m.activeSecondsLive == 70)    // 40 + 30 (백그라운드 600초 제외)
    }

    @Test func completesIfForegroundPastTarget() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start()
        clock.advance(250); m.recompute()     // 포그라운드 유지 시 목표 도달
        #expect(m.isCompleted)
        #expect(m.activeSecondsLive == 100)   // 목표치로 캡
    }

    @Test func stageIndexTracksProgress() {
        let clock = ClockBox()
        let m = make(planned: 600, clock)     // 10분
        m.start()
        clock.advance(300); m.recompute()     // 50%
        #expect(m.stageIndex == 3)            // Int(0.5 * 6)
        #expect(m.stageCaption == "4/6")
    }

    @Test func plannedSecondsLockedWhileActive() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.plannedSeconds = 200                // idle이라 변경 가능
        #expect(m.plannedSeconds == 200)
        m.start()
        m.plannedSeconds = 999                // 진행 중엔 무시
        #expect(m.plannedSeconds == 200)
    }

    // MARK: - 세션 길이: 알 = 고른 시간, 부화 후(동료) = 진화 세션 25분 고정

    @Test func eggSessionUsesChosenLength() {
        let clock = ClockBox()
        let m = make(planned: 4500, clock)          // 75분
        #expect(m.remainingSeconds == 4500)
        m.start()
        clock.advance(1500); m.recompute()
        #expect(!m.isCompleted)
    }

    @Test func companionSessionIsFixedToEvolutionLength() {
        let clock = ClockBox()
        let m = make(planned: 4500, clock)          // 알 때 75분을 골랐어도
        m.companionID = UUID()                      // 부화 후엔
        #expect(m.remainingSeconds == Creature.evolutionSessionSeconds)
        #expect(m.countdownSeconds == Creature.evolutionSessionSeconds)
        m.start()
        clock.advance(Creature.evolutionSessionSeconds); m.recompute()
        #expect(m.isCompleted)
    }

    @Test func evolutionSessionIsTwentyFiveMinutes() {
        #expect(Creature.evolutionSessionSeconds == 1500)   // 25분
    }

    // MARK: - 포기(Stop) 판정 — 별점 요청은 기분 좋은 순간에만

    @Test func stopMidFocusCountsAsGivingUp() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start(); clock.advance(30); m.stop()
        #expect(m.endedByGivingUp)
    }

    @Test func finishingIsNotGivingUp() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start(); clock.advance(30); m.stop()          // 한 번 포기했다가
        m.start(); clock.advance(100); m.recompute()    // 이번엔 끝까지
        m.acknowledgeCompletion()
        #expect(!m.endedByGivingUp)
    }

    @Test func pomodoroStopDuringBreakIsNotGivingUp() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()   // 블록 완료 → 휴식
        #expect(m.isOnBreak)
        m.stop()
        #expect(!m.endedByGivingUp)
    }

    // MARK: - 콜백이 붙기 전에 끝난 세션(콜드런치 복원) — 기록을 잃지 않는다

    @Test func resultsEndedBeforeCallbackAreDeliveredOnce() {
        let clock = ClockBox()
        let m = make(planned: 100, clock)
        m.start(); clock.advance(100); m.recompute()   // 홈이 콜백을 붙이기 전에 완료
        #expect(m.isCompleted)
        var got: [FocusSessionResult] = []
        m.onSessionEnd = { got.append($0) }
        #expect(got.count == 1 && got[0].completed)
        m.onSessionEnd = { got.append($0) }            // 홈이 다시 나타나 또 붙여도
        #expect(got.count == 1)                        // 두 번 주지 않는다
    }

    @Test func pomodoroBlockAfterHatchBelongsToCompanion() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        var got: [FocusSessionResult] = []
        m.onSessionEnd = { got.append($0) }
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()
        clock.advance(PomodoroConfig.breakLength + 1); m.recompute()   // 첫 블록 보상(부화)
        let friend = UUID()
        m.companionID = friend                                          // 홈이 부화 후 동료 지정
        m.startNextBlock()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()
        clock.advance(PomodoroConfig.breakLength + 1); m.recompute()
        #expect(got.map(\.companionID) == [nil, friend])
    }

    /// 업데이트 전 저장된 진행 중 세션(companionID 없음)도 그대로 읽힌다(진행 중 세션을 잃지 않는다).
    @Test func legacyActiveSessionWithoutCompanionDecodes() throws {
        let old = ActiveSession(plannedSeconds: 1500, startedAt: Date(timeIntervalSince1970: 0))
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as? [String: Any])
        json.removeValue(forKey: "companionID")
        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(ActiveSession.self, from: data)
        #expect(decoded.companionID == nil)
        #expect(decoded.plannedSeconds == 1500)
    }

    // MARK: - 포모도로 (블록 체인: 집중 → 휴식 → 휴식 끝에 보상 1회 → 다음 블록)

    private func makePomodoro(_ clock: ClockBox) -> SessionManager {
        let m = SessionManager(plannedSeconds: 100, clock: { clock.now }, persists: false)
        m.mode = .pomodoro
        return m
    }

    /// 한 블록을 끝까지 진행(집중 완료 → 휴식 → 휴식 종료 보상 → 다음 블록 시작). 반환: 이번이 롱브레이크였는지.
    @discardableResult
    private func runOneBlock(_ m: SessionManager, _ clock: ClockBox) -> Bool {
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // 집중 완료 → 휴식
        let wasLong = m.isLongBreak
        let breakLen = wasLong ? PomodoroConfig.longBreakLength : PomodoroConfig.breakLength
        clock.advance(breakLen + 1); m.recompute()                       // 휴식 종료 → 보상(.completed)
        m.startNextBlock()                                               // 다음 블록
        return wasLong
    }

    @Test func pomodoroEntersShortBreakAfterFirstBlock() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        #expect(m.isRunning)
        clock.advance(PomodoroConfig.focusBlock); m.recompute()
        #expect(m.isOnBreak)
        #expect(!m.isRunning)          // 휴식 중엔 집중 아님
        #expect(!m.isLongBreak)        // 1블록째 → 짧은 휴식
        #expect(!m.isCompleted)        // 보상은 휴식 끝에 → 아직 미지급
    }

    /// 휴식 카운트다운은 틱마다 화면에 "바뀌었다"를 알려야 한다. 시계만 읽는 계산값이면
    /// 관찰되는 값이 안 바뀌어 화면이 첫 값(4)에 멈춘다(2026-10-29 실기기, 휴식 끝은 정상).
    @Test func breakCountdownNotifiesTheScreenEveryTick() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // → 휴식
        let flag = ChangeFlag()
        withObservationTracking { _ = m.countdownSeconds } onChange: { flag.hit = true }
        clock.advance(1); m.recompute()                                  // 0.5초 틱 한 번
        #expect(flag.hit, "휴식 중 틱이 화면 갱신을 안 일으킨다")
        #expect(m.countdownSeconds == PomodoroConfig.breakLength - 1)
    }

    /// 집중 카운트다운처럼 휴식도 전체 길이부터 센다(5초 휴식이 4부터 시작하지 않게 — 내림 대신 올림).
    @Test func breakCountdownStartsAtFullLength() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // → 휴식
        clock.now = clock.now.addingTimeInterval(0.3); m.recompute()     // 틱이 휴식 시작 직후에 옴
        #expect(m.countdownSeconds == PomodoroConfig.breakLength)
    }

    @Test func pomodoroGrantsRewardExactlyOnceWhenBreakEnds() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        var rewards = 0
        m.onSessionEnd = { r in if r.completed { rewards += 1 } }
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // → 휴식
        #expect(rewards == 0)                                            // 휴식 자체는 보상 X
        clock.advance(PomodoroConfig.breakLength + 1); m.recompute()     // 휴식 종료 → 보상
        #expect(m.isCompleted)
        #expect(rewards == 1)
        // 재진입(추가 recompute)해도 재지급 없음(cycleRewardGranted 가드).
        clock.advance(5); m.recompute()
        clock.advance(5); m.recompute()
        #expect(rewards == 1)
    }

    @Test func pomodoroSkipBreakGrantsRewardImmediately() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        var rewards = 0
        m.onSessionEnd = { r in if r.completed { rewards += 1 } }
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()          // → 휴식
        #expect(m.isOnBreak)
        m.skipBreak()
        #expect(m.isCompleted)
        #expect(rewards == 1)
    }

    @Test func pomodoroStartNextBlockResetsFocus() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        clock.advance(PomodoroConfig.focusBlock); m.recompute()
        clock.advance(PomodoroConfig.breakLength + 1); m.recompute()     // 보상
        #expect(m.isCompleted)
        m.startNextBlock()
        #expect(m.isRunning)
        #expect(m.activeSecondsLive == 0)                                // 새 블록은 0부터
        #expect(m.pomodoroBlock == 2)                                    // 완료 1블록 + 1
        clock.advance(3); m.recompute()
        #expect(m.activeSecondsLive == 3)
    }

    @Test func pomodoroLongBreakEveryFourthBlock() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        m.start()
        #expect(runOneBlock(m, clock) == false)   // 1블록 → 짧은
        #expect(runOneBlock(m, clock) == false)   // 2블록 → 짧은
        #expect(runOneBlock(m, clock) == false)   // 3블록 → 짧은
        #expect(runOneBlock(m, clock) == true)    // 4블록 → 롱브레이크
        #expect(runOneBlock(m, clock) == false)   // 5블록 → 다시 짧은
    }

    @Test func pomodoroRewardFiresPerBlock() {
        let clock = ClockBox()
        let m = makePomodoro(clock)
        var rewards = 0
        m.onSessionEnd = { r in if r.completed { rewards += 1 } }
        m.start()
        for _ in 0..<4 { runOneBlock(m, clock) }
        #expect(rewards == 4)   // 블록마다 보상 정확히 1회 (누적 아님)
    }
}

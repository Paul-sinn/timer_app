//
//  SessionManager.swift
//  Eggtimer
//
//  집중 세션의 단일 소스(Feature 1). 상태머신(idle→running↔paused→completed)을
//  타임스탬프 기반으로 운영하고, 화면 갱신용 1초 틱과 scenePhase 복귀 시 재계산을 한다.
//  활성 세션 1건은 UserDefaults에 즉시 영속 → 강제종료/크래시 후 복구(이어하기/Done).
//  실제 영속 이력(SwiftData)·통계 연동은 Phase 2-2 범위.
//
//  성장/부화 규칙은 EggState와 동일: 진행도(0...1) → 6단계 알 이미지, 목표 도달 시 부화.
//

import SwiftUI

/// 포모도로 사이클 상수. DEBUG는 검수를 위해 대폭 단축한다.
/// 모델: 25분 집중 → 휴식(짧은/롱) → 휴식 끝에 보상 1회 → Next 블록. 4블록마다 롱브레이크.
enum PomodoroConfig {
    #if DEBUG
    static let focusBlock = 10       // 집중 블록(초) — 검수용
    static let breakLength = 5        // 짧은 휴식(초) — 검수용
    static let longBreakLength = 8    // 롱 휴식(초) — 검수용
    #else
    static let focusBlock = 25 * 60      // 25분 집중
    static let breakLength = 5 * 60      // 5분 짧은 휴식
    static let longBreakLength = 15 * 60 // 15분 롱 휴식
    #endif
    /// 롱브레이크 주기: 이 블록 수마다 짧은 휴식 대신 롱브레이크.
    static let longBreakEvery = 4
}

@Observable
@MainActor
final class SessionManager {
    /// 인사용 표시 이름.
    let displayName: String

    /// 진행 중 세션(nil = idle).
    private(set) var session: ActiveSession?

    /// 화면 갱신을 구동하는 실시간 유효 집중초(틱마다 갱신 → Observation 트리거).
    private(set) var activeSecondsLive: Int = 0

    private var _plannedSeconds: Int

    /// Next 세션의 목표 시간(초). idle일 때만 변경 가능(진행 중엔 무시).
    var plannedSeconds: Int {
        get { _plannedSeconds }
        set { if session == nil { _plannedSeconds = newValue } }
    }

    private var _mode: TimerMode = .free
    /// 타이머 모드(idle일 때만 변경 가능). pomodoro면 25/5 사이클 + 누적 1시간 부화.
    var mode: TimerMode {
        get { _mode }
        set { if session == nil { _mode = newValue } }
    }

    private var ticker: Timer?
    private let clock: () -> Date
    private let persists: Bool
    // v3: 포모도로 블록 체인(completedBlocks·currentBreakIsLong·cycleRewardGranted) 도입으로 포맷 변경.
    // 구버전 진행중(transient) 세션은 무시(durable 부화·진화 이력은 SwiftData라 무손실).
    private static let persistKey = "active_session_v3"

    /// 세션이 끝날 때(Done/Stop) 결과를 전달(영속/통계 기록용). HomeView가 주입.
    /// 붙기 전에 끝난 세션(콜드런치 복원 중 휴식·목표가 끝남)은 모아 뒀다가 붙는 순간 한 번 전달한다.
    var onSessionEnd: ((FocusSessionResult) -> Void)? {
        didSet {
            guard let onSessionEnd, !unsentResults.isEmpty else { return }
            let pending = unsentResults
            unsentResults = []
            pending.forEach(onSessionEnd)
        }
    }
    private var unsentResults: [FocusSessionResult] = []

    /// 현재 동료 캐릭터 id(HomeView가 동료 변화 시 주입). 세션 결과에 귀속 → 진화 단계 정확화.
    /// 알 단계(동료 없음)에선 nil. 진행 중 세션에도 같이 저장해 콜드런치 복원(홈이 아직 안 정함)에서도 맞게 귀속한다.
    var companionID: UUID? {
        didSet {
            guard session != nil, session?.companionID != companionID else { return }
            session?.companionID = companionID
            persist()
        }
    }

    /// 마지막 세션이 집중 도중 Stop으로 끝났는가(포기). 별점 요청은 이때 묻지 않는다.
    private(set) var endedByGivingUp = false

    /// Charging "찌릿" 보너스로 추가된 부화 진행 초(A+ 기믹). 세션 Start 시 0으로 리셋(비영속).
    private var bonusSeconds = 0

    // 이탈 추적(Feature 6) — 현재 세션 누적.
    private var interruptionCount = 0
    private var distracted = false
    private var leftAt: Date?
    /// 직전 포그라운드 복귀 시 이탈했던 시간(초). 복귀 대사 버킷 판정용. 0 = 이탈 없음.
    private(set) var lastAwaySeconds: Int = 0

    init(plannedSeconds: Int = 25 * 60,
         displayName: String = String(localized: "Focused Racoon"),
         clock: @escaping () -> Date = { Date() },
         persists: Bool = true) {
        self._plannedSeconds = plannedSeconds
        self.displayName = displayName
        self.clock = clock
        self.persists = persists
        restore()
    }

    // MARK: - 파생 상태

    var phase: SessionPhase? { session?.phase }
    var isIdle: Bool { session == nil }
    /// 활성 집중 중(휴식은 제외).
    var isRunning: Bool { session?.phase == .running && !isOnBreak }
    var isPaused: Bool { session?.phase == .paused }
    var isCompleted: Bool { session?.phase == .completed }

    /// 포모도로 On a break인지.
    var isOnBreak: Bool { session?.isOnBreak ?? false }
    /// 현재 모드(진행 중이면 세션 모드, idle이면 선택 모드).
    var activeMode: TimerMode { session?.mode ?? mode }

    /// 표시용 목표 시간(idle이면 모드별 기본, 진행 중이면 세션값). 포모도로는 한 블록(=focusBlock).
    private var targetSeconds: Int {
        session?.plannedSeconds ?? nextPlannedSeconds
    }

    /// 다음 세션의 목표. 포모도로 = 한 블록, 알(동료 없음) = 고른 시간, 부화 후(동료) = 진화 세션 고정.
    private var nextPlannedSeconds: Int {
        if mode == .pomodoro { return PomodoroConfig.focusBlock }
        guard companionID != nil else { return plannedSeconds }
        // min: 릴리스 선택지(25/50/75분)에선 항상 25분, DEBUG "10 sec (test)"는 그대로 빨리 검수된다.
        return min(plannedSeconds, Creature.evolutionSessionSeconds)
    }

    /// 남은 시간(초). idle이면 목표 전체.
    var remainingSeconds: Int { max(targetSeconds - activeSecondsLive, 0) }

    /// 타이머에 표시할 카운트다운(초). On a break=휴식 남은시간, 그 외=현재 블록/목표까지.
    var countdownSeconds: Int {
        if isOnBreak { return breakRemainingSeconds }
        guard let s = session else { return nextPlannedSeconds }
        return max(s.plannedSeconds - activeSecondsLive, 0)
    }

    /// 휴식 남은 시간(초). 시계만 읽는 계산값이면 화면이 안 따라와 첫 값에 멈춘다 → 틱마다 저장(`recompute`).
    private(set) var breakRemainingSeconds: Int = 0

    /// 남은 초를 올림 — 집중 카운트다운처럼 5초 휴식은 5부터 센다(내림이면 시작하자마자 4).
    private static func secondsLeft(until end: Date, now: Date) -> Int {
        max(0, Int(end.timeIntervalSince(now).rounded(.up)))
    }

    /// 현재 진행 중인 집중 블록 번호(1부터). 포모도로 캡션용. Done 블록 수 + 1.
    var pomodoroBlock: Int { (session?.completedBlocks ?? 0) + 1 }

    /// 현재 휴식이 롱브레이크인지(표시용).
    var isLongBreak: Bool { session?.currentBreakIsLong ?? false }

    /// 진행도 0...1.
    var progress: Double {
        guard targetSeconds > 0 else { return 0 }
        return min(Double(activeSecondsLive) / Double(targetSeconds), 1)
    }

    /// 알 이미지 단계(0...5) — EggState와 동일 규칙. (부화 진행 스텝퍼용)
    var stageIndex: Int {
        min(max(Int(progress * Double(EggState.visualStages)), 0), EggState.visualStages - 1)
    }

    /// (사용 안 함) 이전 7단계 알 인덱스. 현재 알 표시는 `stageIndex`(6단계)를 쓴다.
    var eggStageIndex: Int {
        min(max(Int(progress * 7), 0), 6)
    }

    /// "MM:SS" 타이머 표시(맥락별 카운트다운).
    var timerDisplay: String {
        let s = countdownSeconds
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// 부화 진행 스텝 캡션 "n/6".
    var stageCaption: String { "\(stageIndex + 1)/\(EggState.visualStages)" }

    /// 상태 문구.
    var statusText: String {
        if isOnBreak { return String(localized: "Taking a break ☕") }
        switch phase {
        case .running:   return activeMode == .pomodoro ? String(localized: "Focus block \(pomodoroBlock)") : String(localized: "Focusing")
        case .paused:    return String(localized: "Paused")
        case .completed: return String(localized: "Ready to hatch!")
        case nil:        return String(localized: "Ready to focus?")
        }
    }

    // MARK: - 생명주기

    func start() {
        guard session == nil else { return }
        // 포모도로는 블록마다 보상 → 블록 체인. free 알 = 선택 시간, 부화 후 = 진화 세션 고정.
        var s = ActiveSession(plannedSeconds: nextPlannedSeconds, startedAt: clock(), mode: mode)
        s.phase = .running
        s.companionID = companionID
        session = s
        activeSecondsLive = 0
        bonusSeconds = 0
        interruptionCount = 0
        distracted = false
        leftAt = nil
        ScreenAwake.set(true)
        startTicker()
        persist()
    }

    func pause() {
        guard var s = session, s.phase == .running, !s.isOnBreak else { return }
        s.accumulatedActiveSeconds = s.activeSeconds(now: clock())
        s.lastResumedAt = nil
        s.phase = .paused
        session = s
        stopTicker()
        ScreenAwake.set(false)
        persist()
    }

    func resume() {
        guard var s = session, s.phase == .paused else { return }
        s.lastResumedAt = clock()
        s.phase = .running
        session = s
        ScreenAwake.set(true)
        startTicker()
        recompute()
        persist()
    }

    /// Stop(부화 없음). 의미 있는 집중이 있었으면 미Done 세션으로 기록.
    /// 완료(.completed)된 세션은 완료 순간 이미 기록했으므로 다시 남기지 않는다(부화 연출 중 전환 등).
    func stop() {
        recompute()
        if let s = session, s.phase != .completed, activeSecondsLive > 0 {
            emit(buildResult(from: s, completed: false))
        }
        // 휴식 중·완료 뒤 Stop은 블록을 끝낸 뒤 쉬는 것이라 포기가 아니다.
        endedByGivingUp = session.map { $0.phase != .completed && !$0.isOnBreak } ?? false
        clearSession()
    }

    /// Done 처리 후 호출 — 부화 소비가 끝났으니 idle로 리셋.
    func acknowledgeCompletion() {
        guard session?.phase == .completed else { return }
        endedByGivingUp = false
        clearSession()
    }

    /// 끝난 세션 결과를 홈에 넘긴다. 아직 콜백이 없으면(복원 중) 모아 둔다.
    private func emit(_ result: FocusSessionResult) {
        if let onSessionEnd { onSessionEnd(result) } else { unsentResults.append(result) }
    }

    // MARK: - 틱 / 재계산

    /// scenePhase 복귀·틱에서 호출. 휴식 종료(→보상)/블록 Done(→휴식)/목표 도달(free Done)을 처리한다.
    func recompute() {
        guard let s = session else { return }
        let now = clock()

        // On a break: 카운트다운만, 종료 시 이번 블록 보상 지급 + Next 블록.
        if s.isOnBreak {
            if let end = s.breakEndsAt {
                breakRemainingSeconds = Self.secondsLeft(until: end, now: now)
                if now >= end { endBreakAndReward(at: now) }
            }
            return
        }

        // 타임스탬프 유효 집중초 + 충전 보너스(목표치로 캡).
        activeSecondsLive = min(s.activeSeconds(now: now) + bonusSeconds, s.plannedSeconds)

        guard s.phase == .running, activeSecondsLive >= s.plannedSeconds else { return }

        if s.mode == .pomodoro {
            enterBreakAfterBlock(at: now)   // 블록 집중 Done → 휴식(보상은 휴식 끝에)
        } else {
            complete()                       // free: 목표 도달 → 즉시 Done·보상
        }
    }

    /// 포모도로 집중 블록 Done → 휴식 Start(4블록마다 롱). 보상은 휴식이 끝날 때 지급한다.
    private func enterBreakAfterBlock(at now: Date) {
        guard var s = session else { return }
        s.accumulatedActiveSeconds = min(s.activeSeconds(now: now), s.plannedSeconds)
        s.lastResumedAt = nil
        s.completedBlocks += 1
        let isLong = s.completedBlocks % PomodoroConfig.longBreakEvery == 0
        s.currentBreakIsLong = isLong
        s.cycleRewardGranted = false
        let length = isLong ? PomodoroConfig.longBreakLength : PomodoroConfig.breakLength
        s.breakEndsAt = now.addingTimeInterval(Double(length))
        session = s
        breakRemainingSeconds = length
        activeSecondsLive = s.accumulatedActiveSeconds
        ScreenAwake.set(false)              // 틱은 유지(휴식 종료 자동 감지)
        persist()
    }

    /// 휴식 종료 → 이번 블록 보상(부화/진화) **1회** 지급 → .completed 전이.
    /// HomeView가 연출 후 `startNextBlock()`을 호출해 Next 블록으로 이어간다. 휴식 자체는 보상을 주지 않는다.
    private func endBreakAndReward(at now: Date) {
        guard var s = session, s.isOnBreak else { return }
        s.breakEndsAt = nil
        s.lastResumedAt = nil
        s.phase = .completed
        activeSecondsLive = s.plannedSeconds

        if s.cycleRewardGranted {
            // 이미 지급됨(크래시/재진입 방어) → 재지급 없이 Next 블록으로.
            session = s
            startNextBlock()
            return
        }
        s.cycleRewardGranted = true          // 지급 플래그를 먼저 영속(중복 지급 차단)
        session = s
        stopTicker()
        ScreenAwake.set(false)
        persist()
        emit(buildResult(from: s, completed: true))   // 이력 기록(진화 카운트). 부화 연출은 HomeView가 .completed 관찰
    }

    /// 포모도로: 보상 연출이 끝난 뒤 Next 집중 블록 Start(누적 리셋, .running).
    func startNextBlock() {
        guard var s = session, s.mode == .pomodoro else { return }
        s.accumulatedActiveSeconds = 0
        s.lastResumedAt = clock()
        s.breakEndsAt = nil
        s.currentBreakIsLong = false
        s.cycleRewardGranted = false
        s.phase = .running
        session = s
        activeSecondsLive = 0
        bonusSeconds = 0
        ScreenAwake.set(true)
        startTicker()
        persist()
    }

    /// 휴식 건너뛰고 바로 이번 블록 보상 지급 + Next 블록.
    func skipBreak() {
        guard isOnBreak else { return }
        endBreakAndReward(at: clock())
    }

    /// 백그라운드 진입 시: 집중 중이면 **자동 Pause**(누적 고정, 백그라운드 시간 미포함).
    /// 세션은 유지되므로 복귀/재실행 시 이어서 진행(초기화 아님). 이탈 Start 시각도 기록(복귀 분류용).
    /// On a break 이탈은 집중 이탈로 치지 않으며 휴식 카운트다운은 계속 흐른다.
    func handleBackground() {
        if isRunning, var s = session {
            leftAt = clock()
            s.accumulatedActiveSeconds = s.activeSeconds(now: clock())
            s.lastResumedAt = nil        // 벽시계 카운트 정지(누적만 남김)
            session = s
            stopTicker()
            persist()
        }
        ScreenAwake.set(false)
    }

    /// 포그라운드 복귀 시: 이탈 시간 분류 → 얼려둔 집중 자동 재개 → 재계산 → 화면 유지 재적용.
    func handleForeground() {
        if let left = leftAt, isRunning {
            let away = max(0, Int(clock().timeIntervalSince(left)))
            lastAwaySeconds = away
            let severity = Interruption.severity(awaySeconds: away)
            if severity.counts { interruptionCount += 1 }
            if severity == .distracted { distracted = true }
        } else {
            lastAwaySeconds = 0
        }
        leftAt = nil
        // 백그라운드에서 얼려둔 집중 재개(누적 유지, 지금부터 다시 카운트).
        if var s = session, s.phase == .running, !s.isOnBreak, s.lastResumedAt == nil {
            s.lastResumedAt = clock()
            session = s
            startTicker()
        }
        recompute()
        if isRunning { ScreenAwake.set(true) }
    }

    private func complete() {
        guard var s = session else { return }
        s.accumulatedActiveSeconds = s.plannedSeconds
        s.lastResumedAt = nil
        s.phase = .completed
        session = s
        activeSecondsLive = s.plannedSeconds
        stopTicker()
        ScreenAwake.set(false)
        emit(buildResult(from: s, completed: true))
        persist()
    }

    /// 현재 누적 상태로 세션 결과 값을 만든다.
    private func buildResult(from s: ActiveSession, completed: Bool) -> FocusSessionResult {
        FocusSessionResult(
            startedAt: s.startedAt,
            plannedSeconds: s.plannedSeconds,
            activeSeconds: activeSecondsLive,
            interruptionCount: interruptionCount,
            distracted: distracted,
            completed: completed,
            companionID: s.companionID ?? companionID,   // ?? : 업데이트 전에 저장된 진행 중 세션(필드 없음)
            mode: s.mode
        )
    }

    /// Charging "찌릿" 부화 보너스(A+ 기믹). 집중 중일 때만, 목표의 fraction만큼 진행도 추가.
    /// 반환: 실제 적용된 보너스 비율(0이면 미적용). 표시용.
    @discardableResult
    func applyChargeBonus(fraction: Double) -> Double {
        guard isRunning, let s = session else { return 0 }
        let add = max(1, Int(Double(s.plannedSeconds) * fraction))
        bonusSeconds += add
        recompute()
        persist()
        return Double(add) / Double(max(s.plannedSeconds, 1))
    }

    private func clearSession() {
        session = nil
        activeSecondsLive = 0
        bonusSeconds = 0
        stopTicker()
        ScreenAwake.set(false)
        UserDefaults.standard.removeObject(forKey: Self.persistKey)
    }

    private func startTicker() {
        stopTicker()
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.recompute() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    // MARK: - 영속 / 복구

    private func persist() {
        guard persists, let s = session else { return }
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: Self.persistKey)
        }
    }

    private func restore() {
        guard persists,
              let data = UserDefaults.standard.data(forKey: Self.persistKey),
              var s = try? JSONDecoder().decode(ActiveSession.self, from: data)
        else { return }

        // 콜드런치 = 포그라운드 진입. 백그라운드에서 얼려둔(lastResumedAt=nil) 집중을 재개.
        // On a break이면 건드리지 않음(휴식 카운트다운은 recompute가 처리).
        if s.phase == .running, !s.isOnBreak, s.lastResumedAt == nil {
            s.lastResumedAt = clock()
        }
        session = s
        activeSecondsLive = s.activeSeconds(now: clock())
        switch s.phase {
        case .running:
            startTicker()
            recompute()   // 백그라운드 동안의 휴식 종료/목표 도달을 즉시 반영
        case .completed where s.mode == .pomodoro && s.cycleRewardGranted:
            // 포모도로 블록 보상은 이미 지급됨(재Start 전 크래시/종료) → 재지급 없이 Next 블록 이어가기.
            startNextBlock()
        case .paused, .completed:
            break
        }
    }
}

extension SessionManager {
    /// 검수/프리뷰용: 특정 진행도에서 Pause된 세션을 가진 매니저(영속 X).
    static func preview(progress: Double, plannedSeconds: Int = 60 * 60,
                        displayName: String = String(localized: "Focused Racoon")) -> SessionManager {
        let m = SessionManager(plannedSeconds: plannedSeconds, displayName: displayName, persists: false)
        var s = ActiveSession(plannedSeconds: plannedSeconds, startedAt: Date(), phase: .paused)
        s.accumulatedActiveSeconds = Int(Double(plannedSeconds) * min(max(progress, 0), 1))
        m.session = s
        m.activeSecondsLive = s.accumulatedActiveSeconds
        return m
    }
}

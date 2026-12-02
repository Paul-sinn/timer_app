//
//  HomeView.swift
//  Eggtimer
//
//  홈 탭. 다크+골드 톤. 헤더 / 집중 시간 선택 칩 / 대형 타이머 / 중앙 픽셀 알 /
//  6단계 Hatch progress / Start·Pause·이어서·Stop 컨트롤.
//  실제 동작: SessionManager가 타임스탬프 기반으로 카운트다운하고, 목표 도달 시
//  확률표대로 자동 부화 → 결과 시트 → 컬렉션 반영. (Feature 1·2·7)
//

import SwiftUI
import AVFoundation
import OSLog
import StoreKit

struct HomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.appTheme) private var theme
    @State private var session: SessionManager
    private let store: CollectionStore
    private let history: FocusHistoryStore
    /// 로그인 시 부화·세션종료를 원격에 동기화(비로그인 시 무시).
    private let sync: SyncCoordinator?
    /// 부화 후 알 자리를 대체해 표시 중인 생명체("Get new egg" 전까지 유지).
    @State private var hatchling: Creature?
    /// 캐릭터 말풍선 대사 선택기(Feature 4).
    @State private var dialogue = DialogueManager()
    /// 이번 세션에서 마지막으로 focus tick을 발화한 분. 3분 간격 중복 방지.
    @State private var lastTickMinute = 0
    /// 이번 세션에서 마지막으로 발화한 알 마일스톤(분). 알의 의심→존중→자부심 서사.
    @State private var lastMilestone = 0
    /// 방금 진화한 단계(연출/문구 노출용, 잠시 후 nil). nil = 진화 연출 없음.
    @State private var justEvolvedStage: Int?
    /// 올릴 때마다 동료가 한 번 폴짝(탭·말풍선 반응).
    @State private var creatureReaction = 0
    /// 동료 연타 감지 → "그만 만져" 대사.
    @State private var pokes = PokeCounter()
    /// 현재 동료의 id(영속). 콜드런치(앱 재Start) 후 컬렉션에서 같은 개체를 복원해 홈에 다시 표시.
    /// 빈 문자열 = 동료 없음(첫 부화 전 또는 'Get new egg' 직후).
    @AppStorage("companionCreatureID") private var companionID = ""
    /// 고른 월드(영속). 미구매·환불이면 `world`가 기본 월드로 되돌린다.
    @AppStorage(World.storageKey) private var worldRaw = World.classic.rawValue
    /// 유료 월드 소유 확인(앱 루트에서 주입).
    @Environment(ProAccess.self) private var pro
    /// 부화 버스트 영상 재생 중(캐릭터 등장 시점에 false).
    @State private var bornEffect = false
    /// 화면 전체 섬광 오버레이 활성. 영상보다 조금 더 오래 남아 캐릭터를 빛 속에서 드러낸다.
    @State private var revealFlash = false
    /// 지금 부화 중인 캐릭터의 등급. 섬광 색을 정한다(빛이 먼저 등급을 알려준다).
    @State private var revealRarity: Rarity = .common
    /// body 식을 짧게 두려고 뺀 계산(HomeView.body는 타입체커 한계에 가깝다).
    private var revealEdge: Color { AppColor.hatchFlashEdge(for: revealRarity) }
    /// 임팩트 화면 흔들림 진행도(0 → 1). 애니메이션되며 HatchReveal.shakeOffset을 그린다.
    @State private var shakeProgress: Double = 0
    /// 알의 화면 좌표. 섬광이 화면 중앙이 아니라 알 자리에서 터지게 한다.
    @State private var revealOrigin: CGPoint?
    /// "동작 줄이기"가 켜져 있으면 화면 흔들림을 건너뛴다(멀미·광과민성 배려).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 충전 감지(A+ 기믹). Charging 집중하면 알이 찌릿하며 부화 살짝 가속.
    @State private var battery = BatteryMonitor()
    /// 찌릿 스파크 연출 순간 토글.
    @State private var zapFlash = false
    /// 직전 찌릿으로 받은 보너스 %(표시용, 잠시 후 nil).
    @State private var zapBonusPercent: Int?
    /// Settings 시트 표시(우상단 기어).
    @State private var showSettings = false
    /// 빠른 배경 선택(우상단 붓 버튼).
    @State private var showThemes = false
    /// "New egg" OK 다이얼로그 표시(실수 탭 방지).
    @State private var showNewEggConfirm = false
    /// 집중 시간 보상 안내 시트 표시("?" 버튼·첫 실행 1회).
    @State private var showLuckCard = false
    @State private var showPomodoroInfo = false
    /// 보상 안내를 이미 봤는지(첫 실행에만 자동 노출). 이후엔 "?" 버튼으로만.
    @AppStorage("home.seenFocusLuckTip") private var seenFocusLuckTip = false
    /// 진동(부화·진화·휴식 진입 햅틱) 사용 여부.
    @AppStorage(AppSettings.hapticsKey) private var hapticsEnabled = AppSettings.defaultOn
    /// 효과음(부화 "팡"·레어/진화 반짝임) 사용 여부. 알 금 소리는 EggView가 같은 키로 읽는다.
    @AppStorage(AppSettings.soundEffectsKey) private var soundEffectsEnabled = AppSettings.soundEffectsDefault
    /// 로컬 알림 사용 여부. 백그라운드 알림 예약·권한 요청을 게이트.
    @AppStorage(AppSettings.notificationsKey) private var notificationsEnabled = AppSettings.defaultOn
    /// 별점 요청(창을 띄울지는 애플이 정한다). 규칙은 ReviewPrompt.
    @Environment(\.requestReview) private var requestReview
    /// 마지막으로 별점을 요청한 앱 버전(같은 버전에선 한 번).
    @AppStorage(ReviewPrompt.lastVersionKey) private var lastReviewVersion = ""
    /// 마지막으로 별점을 요청한 마일스톤(같은 마일스톤은 한 번). 0 = 아직 없음.
    @AppStorage(ReviewPrompt.lastMilestoneKey) private var lastReviewMilestone = 0

    /// 집중 중 대사 발화 간격(분). 3분마다 현재 화자 풀에서 한마디.
    private static let tickIntervalMinutes = 3
    /// 알(부화 전) 서사 마일스톤(분). 의심→존중→자부심으로 톤이 진화하는 지점.
    private static let eggMilestones = [5, 10, 15, 30, 45, 60]
    /// 연속일에 해당하는 가장 높은 스트릭 임계값(없으면 nil).
    private static func streakThreshold(for streak: Int) -> Int? {
        [100, 30, 7, 3].first { streak >= $0 }
    }

    /// 배너·상점 탭에서 온 "이 월드로" 요청. 월드 버튼(WorldPicker)이 받아 같은 흐름으로 처리한다.
    @Binding private var worldRequest: World?

    init(session: SessionManager,
         store: CollectionStore = CollectionStore(),
         history: FocusHistoryStore = FocusHistoryStore(),
         sync: SyncCoordinator? = nil,
         worldRequest: Binding<World?> = .constant(nil)) {
        _worldRequest = worldRequest
        _session = State(initialValue: session)
        self.store = store
        self.history = history
        self.sync = sync
    }

    /// 집중 시간 선택지(초). DEBUG에서는 빠른 검수용 10초 포함.
    private var durationOptions: [(label: String, seconds: Int)] {
        #if DEBUG
        return [(String(localized: "10 sec (test)"), 10), (String(localized: "25 min"), 25 * 60), (String(localized: "50 min"), 50 * 60), (String(localized: "75 min"), 75 * 60)]
        #else
        return [(String(localized: "25 min"), 25 * 60), (String(localized: "50 min"), 50 * 60), (String(localized: "75 min"), 75 * 60)]
        #endif
    }

    private var selectedDurationLabel: String {
        durationOptions.first { $0.seconds == session.plannedSeconds }?.label ?? String(localized: "Focus mode")
    }

    /// 포모도로 안내 캡션(집중/휴식/보상 규칙).
    private var pomodoroCaption: String {
        let f = PomodoroConfig.focusBlock, b = PomodoroConfig.breakLength
        let lb = PomodoroConfig.longBreakLength, every = PomodoroConfig.longBreakEvery
        func fmt(_ s: Int) -> String { s >= 60 ? String(localized: "\(s / 60) min") : String(localized: "\(s) sec") }
        return String(localized: "\(fmt(f)) focus · hatch/evolve after each \(fmt(b)) break · long \(fmt(lb)) break every \(every) blocks")
    }

    /// 현재 휴식에 보여줄 장면. 롱브레이크=낮잠, 짧은 휴식=커피/스트레칭 번갈아.
    private var breakScene: BreakScene {
        if session.isLongBreak { return .nap }
        return session.pomodoroBlock % 2 == 0 ? .stretch : .coffee
    }

    /// 세션 완료 처리(자동 onChange · 수동 "Reveal" 공통). 알이면 부화, 동료가 있으면 진화 후 이어가기.
    /// 콜드런치 복원 중에 이미 끝난 세션은 onChange가 안 불려 "Reveal"로 들어온다 — 동료가 있어도 멈추지 않게.
    private func handleCompletion() {
        if hatchling == nil {
            triggerHatch()                    // 첫 부화(첫 블록): 알 → 캐릭터
        } else if companionStage >= Creature.maxEvolutionStage {
            // 최종 진화: 더 진화 없음 → 포모도로는 Next 블록, free는 Next 세션으로 끊김없이.
            advanceAfterReward(startFresh: true)
        } else {
            advanceAfterReward(startFresh: false)   // 진화 연출 후 이어감(포모도로)/idle(free)
        }
    }

    /// 부화 처리(자동·수동 공통 단일 진입점). 캐릭터를 알 자리에 유지하고 성격대로 인사시킨다.
    private func triggerHatch() {
        guard hatchling == nil, !bornEffect else { return }   // 중복 방지(버스트 중 재진입 차단)
        let draws = FocusReward.draws(focusSeconds: session.activeSecondsLive)  // 집중 길이 보상(best-of-N)
        let born = store.hatch(in: world, draws: draws)   // 고른 월드 규칙으로 부화 + 컬렉션 반영(영속)
        logHatchForDebug(focusSeconds: session.activeSecondsLive, draws: draws, born: born)
        sync?.pushNewCreature(born)                   // 로그인 시 원격 동기화
        bornEffect = true                             // 알 자리에 버스트 영상 재생(몬스터 아직 X)
        revealRarity = born.rarity                    // 섬광 색 = 등급(레어 파랑·전설 보라)
        revealFlash = true                            // 화면 전체 섬광 시작(영상보다 오래 남는다)
        HatchHaptics.shared.play(enabled: hapticsEnabled)   // 충전 떨림 → 임팩트 → 등장(영상과 같은 시계)
        Task { @MainActor in
            // ── 임팩트: 껍질이 벌어지는 순간(영상 1.28초). 화면을 한 번 흔든다. ──
            try? await Task.sleep(for: .seconds(HatchReveal.impact))
            SoundPlayer.shared.play(.hatchPop, enabled: soundEffectsEnabled)   // 껍질이 터지는 "팡"
            if !reduceMotion {
                shakeProgress = 0
                withAnimation(.linear(duration: HatchReveal.shakeDuration)) { shakeProgress = 1 }
            }

            // ── 등장: 섬광이 아직 사그라드는 중에 캐릭터가 빛 속에서 나온다. ──
            try? await Task.sleep(for: .seconds(HatchReveal.creatureEntry - HatchReveal.impact))
            hatchling = born                          // 태어난 캐릭터 노출
            SoundPlayer.shared.play(SoundEffect.reveal(for: born.rarity), enabled: soundEffectsEnabled)  // 레어 이상만 반짝
            bornEffect = false                        // 영상 내림 → 캐릭터가 알 자리를 차지
            companionID = born.id.uuidString          // 콜드런치 복원용 영속
            session.companionID = born.id             // 이후 세션을 이 캐릭터에 귀속(진화 단계)
            dialogue.fire(.greeting, speaker: .creature(born.personality))  // 성격 대사
            advanceAfterReward(startFresh: false)     // 포모도로=Next 블록 / free=idle(인라인 리빌)

            // ── 잔광: 섬광이 완전히 꺼질 때까지 오버레이를 유지한다. ──
            try? await Task.sleep(for: .seconds(HatchReveal.flashEnd - HatchReveal.creatureEntry))
            revealFlash = false

            // ── 별점 요청: 연출이 다 끝나고 잠깐 뒤(조용한 순간 후보 1). ──
            try? await Task.sleep(for: ReviewPrompt.delay)
            requestReviewIfDue()
        }
    }

    /// 조용한 순간 후보 2: 세션이 끝나 쉬는 상태가 된 뒤(포모도로는 부화 직후 다음 블록이 바로 시작돼 여기서 묻는다).
    private func requestReviewSoon() {
        Task { @MainActor in
            try? await Task.sleep(for: ReviewPrompt.delay)
            requestReviewIfDue()
        }
    }

    /// 마일스톤(3·10·30번째 부화)을 지났고 지금 조용하면 별점을 요청하고, 그 마일스톤·앱 버전을 적어 둔다.
    private func requestReviewIfDue() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard let milestone = ReviewPrompt.milestoneToRequest(
            hatchCount: store.creatures.count, lastMilestone: lastReviewMilestone,
            appVersion: version, lastVersion: lastReviewVersion,
            sessionIdle: session.isIdle, hatching: bornEffect || revealFlash,
            sheetPresented: showLuckCard || showPomodoroInfo || Self.isPresentingModal,
            appActive: scenePhase == .active) else { return }
        lastReviewVersion = version
        lastReviewMilestone = milestone
        requestReview()
    }

    /// 시트·알림·팝오버가 떠 있는지(설정·구매 화면·상점 탭 구매 시트 등).
    /// 시트 상태가 여러 뷰(WorldPicker·ShopView…)에 흩어져 있어 창에서 직접 본다.
    private static var isPresentingModal: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .contains { $0.presentedViewController != nil }
    }

    /// 부화 1회의 입력·결과를 한 줄로 남긴다(DEBUG 전용, 릴리스엔 코드 자체가 없음).
    /// "특정 종만 자주 나온다"는 체감을 코드로는 판정할 수 없어서 실기기 실측용으로 둔다.
    ///
    /// 보는 법: Xcode 콘솔에서 `hatch`로 필터. 폰만 있을 땐 Console.app에서
    /// subsystem `com.paulsin.hatchly`, category `hatch`.
    ///
    /// 가장 먼저 볼 것은 `forcedSpecies`·`forcedDraws`다. 마이페이지 개발자 섹션에서
    /// 한 번이라도 만졌으면 UserDefaults에 남아 확률을 통째로 무시한다.
    private func logHatchForDebug(focusSeconds: Int, draws: Int, born: Creature) {
        #if DEBUG
        // privacy: .public 없이는 OSLog가 값을 <private>로 가려서 기기에서 숫자가 안 보인다.
        Self.hatchLog.debug("""
            hatch | focusSec=\(focusSeconds, privacy: .public) \
            draws=\(draws, privacy: .public) \
            forcedDraws=\(DebugHatch.forcedDraws.map(String.init) ?? "nil", privacy: .public) \
            effective=\(DebugHatch.effectiveDraws(for: draws), privacy: .public) \
            forcedSpecies=\(DebugHatch.forcedSpecies?.rawValue ?? "nil", privacy: .public) \
            | rarity=\(born.species.rarity.rawValue, privacy: .public) \
            species=\(born.species.rawValue, privacy: .public) \
            form=\(born.imageName, privacy: .public)
            """)
        #endif
    }

    #if DEBUG
    /// 기존 로깅 패턴과 동일한 subsystem(RemoteConfig·SyncCoordinator 참고).
    private static let hatchLog = Logger(subsystem: "com.paulsin.hatchly", category: "hatch")
    #endif

    /// 보상 소비 후 Next 상태로. 포모도로는 끊김없이 Next 집중 블록으로 이어가고,
    /// free는 idle로 돌아간다(startFresh=최종진화 후 새 세션 자동 Start으로 흐름 유지).
    private func advanceAfterReward(startFresh: Bool) {
        if session.activeMode == .pomodoro {
            session.startNextBlock()
        } else {
            session.acknowledgeCompletion()
            if startFresh { session.start() }
        }
    }

    /// 집중 Start(Start/Keep focusing) — 알림 권한을 1회 요청하고 세션을 Start한다.
    private func beginFocus() {
        justEvolvedStage = nil
        if notificationsEnabled { Task { await FocusNotifier.requestAuthorization() } }
        session.start()
    }

    /// 현재 동료를 보내고 New egg을 받는다(진행 중이면 세션 Stop·기록 후 알로 리셋).
    /// 부화 버스트 중엔 거절: 끝나면 부화 task가 동료를 다시 앉혀 리셋이 무효가 된다(월드 전환도 이 길을 탄다).
    private func takeNewEgg() {
        guard !bornEffect else { return }
        session.stop()
        hatchling = nil
        justEvolvedStage = nil
        companionID = ""                              // 의도적으로 동료 비움 → 복원 안 함
        session.companionID = nil                     // 알 단계 세션은 귀속 없음
    }

    /// 콜드런치 후 저장된 동료를 컬렉션에서 복원(개체가 남아있을 때만).
    private func restoreCompanionIfNeeded() {
        guard hatchling == nil, !companionID.isEmpty else { return }
        if let saved = store.creatures.first(where: { $0.id.uuidString == companionID }) {
            hatchling = saved
            session.companionID = saved.id            // 복원된 동료에 이후 세션 귀속
        } else {
            companionID = ""                          // 개체가 사라졌으면(Delete 등) 플래그 정리
        }
    }

    /// 백그라운드 진입 시 알림 예약.
    /// - On a break: 벽시계로 계속 흐르므로 "휴식 끝" 단건 예약(유효).
    /// - 집중 중: 이탈=자동 Pause라 백그라운드에서 진행 안 됨 → 진행 알림 대신
    ///   "돌아와" 이탈 넛지를 드물게(2·15·40분) 예약. 복귀 시 cancel()로 전부 Cancel.
    private func scheduleFocusNotification() {
        guard notificationsEnabled else { return }   // 알림 끄면 예약 안 함
        if session.isOnBreak {
            FocusNotifier.schedule(title: String(localized: "Break's over! ☕️"),
                                   body: String(localized: "Time to focus again."),
                                   after: session.breakRemainingSeconds)
        } else if session.isRunning {
            FocusNotifier.scheduleDistractionNudges([
                ("Hatcho", String(localized: "🐣 Your focus paused — come back and continue"), 120),
                ("Hatcho", String(localized: "⏰ Still away? Come back for a bit?"), 900),
                ("Hatcho", String(localized: "😴 Tired of waiting… come back soon"), 2400),
            ])
        }
    }

    var body: some View {
        ZStack {
            ThemedBackground()
            if world.hasSnowfall { SnowfallView() }   // 배경 위·UI 아래

            // 크기 판단은 기기 종류가 아니라 실제 받은 창 크기로(아이패드 Split View도 아이폰만큼 좁아진다).
            GeometryReader { proxy in
                if AppLayout.usesSideBySide(width: proxy.size.width, height: proxy.size.height) {
                    sideBySideLayout(in: proxy.size)
                } else {
                    singleColumnLayout(in: proxy.size)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: hasCompanion)
            .screenShake(progress: shakeProgress)   // 임팩트 순간 화면이 한 번 흔들린다(배경은 고정)
        }
        // 화면을 가득 채우는 부화 섬광. 탭바·안전영역까지 덮도록 ZStack 바깥에 얹는다.
        .onPreferenceChange(HatchRevealOriginKey.self) { revealOrigin = $0 }
        .overlay { if revealFlash { HatchRevealOverlay(origin: revealOrigin, edge: revealEdge) } }
        .onChange(of: session.isCompleted) { _, completed in
            if completed { handleCompletion() }
        }
        .onChange(of: companionStage) { old, new in
            // 동료가 한 단계 진화(Keep focusing 1세션 Done). 등장 연출은 centerStage의 .id 변화가 재생.
            guard new > old, hatchling != nil else { return }
            justEvolvedStage = new
            SoundPlayer.shared.play(.sparkle, enabled: soundEffectsEnabled)   // 진화 반짝임
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                if justEvolvedStage == new { justEvolvedStage = nil }   // 연출 문구 자동 해제
            }
        }
        .onChange(of: session.isOnBreak) { _, onBreak in
            if onBreak { dialogue.fire(.breakStart) }   // 휴식 진입 시 알 한마디
        }
        .onChange(of: session.isRunning) { _, running in
            // 새 Start(activeSecondsLive == 0)에만 Start/스트릭 대사. resume에는 발화 안 함.
            guard running, session.activeSecondsLive == 0 else { return }
            lastTickMinute = 0
            lastMilestone = 0
            let streak = StatsEngine.currentStreak(history.sessions)
            if let t = Self.streakThreshold(for: streak) {
                dialogue.fire(.streak(days: t))       // 스트릭 인정(의심→존중→자부심)
            } else {
                dialogue.fire(.sessionStart)
            }
        }
        .onChange(of: session.activeSecondsLive) { _, secs in
            guard session.isRunning else { return }
            let minutes = secs / 60
            // 알(부화 전): 5·10·15·30·45·60분 서사 마일스톤 우선(의심→존중→자부심).
            if hatchling == nil,
               let m = Self.eggMilestones.last(where: { $0 <= minutes && $0 > lastMilestone }) {
                lastMilestone = m
                lastTickMinute = minutes                 // 같은 분 tick 중복 방지
                dialogue.fire(.focusMilestone(minutes: m))
                return
            }
            // 그 외(빈 구간·부화 후): 3분마다 현재 화자 풀에서 랜덤 한마디.
            if minutes >= lastTickMinute + Self.tickIntervalMinutes {
                lastTickMinute = minutes
                let speaker: DialogueSpeaker = hatchling.map { .creature($0.personality) } ?? .egg
                dialogue.fire(.focusTick, speaker: speaker)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                FocusNotifier.cancel()             // 복귀 시 예약 알림 Cancel(화면에서 직접 보임)
                session.handleForeground()
                if session.lastAwaySeconds > 0 {   // 집중 중 이탈했다가 복귀
                    dialogue.fire(.appReturn(ReturnBucket.from(awaySeconds: session.lastAwaySeconds)))
                }
            case .background:
                session.handleBackground()
                scheduleFocusNotification()        // 백그라운드에서 Next 전환(부화/휴식 종료) 알림 예약
            default:
                break
            }
        }
        // 부화 햅틱은 HatchHaptics(CoreHaptics)가 폭발 순간에 맞춰 재생한다.
        // 여기서 .sensoryFeedback을 또 걸면 캐릭터 등장 시점에 한 번 더 울려 박자가 흐트러진다.
        .sensoryFeedback(trigger: companionStage) { _, _ in hapticsEnabled ? .success : nil }       // 진화 순간 햅틱
        .sensoryFeedback(trigger: session.isOnBreak) { _, _ in hapticsEnabled ? .impact(weight: .medium) : nil }  // 휴식 진입 햅틱
        .sheet(isPresented: $showSettings) { SettingsView() }
        .overlay { if showLuckCard { luckCardModal } }
        .overlay { if showPomodoroInfo { pomodoroInfoModal } }
        .alert("Get a new egg?", isPresented: $showNewEggConfirm) {
            Button("Get new egg", role: .destructive) { takeNewEgg() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your current friend stays in your collection, but Home restarts from a new egg.")
        }
        .onAppear {
            restoreCompanionIfNeeded()   // 콜드런치 후 동료 복원(알이 아니라 키우던 캐릭터로)
            // 세션 종료(Done/Stop) 시 이력에 기록(영속 + 통계) + 로그인 시 원격 동기화.
            session.onSessionEnd = { result in
                history.record(result)
                sync?.pushNewSession(result)
            }
            if session.isIdle && hatchling == nil { dialogue.fire(.idle) }
            // 첫 실행 1회만 보상 안내 자동 노출(이후엔 "?" 버튼으로).
            if !seenFocusLuckTip {
                seenFocusLuckTip = true
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showLuckCard = true }
            }
            // 부화 버스트 사전 로딩 → 첫 재생 시 디코딩 버벅임 방지.
            // 영상 경로면 플레이어를 미리 세워두고, PNG 폴백 경로면 이미지를 미리 디코딩한다.
            if HatchBurstAsset.isAvailable {
                HatchBurstPlayback.shared.prepare()
            } else {
                for name in HatchBurstView.assetNames { _ = UIImage(named: name) }
            }
            for frame in world.hatchBurst?.frames ?? [] { _ = UIImage(named: frame.name) }   // 월드 PNG 버스트(선물상자)
            // 햅틱 엔진도 미리 세운다. 부화 순간에 처음 만들면 첫 진동이 늦게 온다.
            if hapticsEnabled { HatchHaptics.shared.prepare() }
            if soundEffectsEnabled { SoundPlayer.shared.prepare() }   // 효과음도 미리 읽어 첫 소리가 늦지 않게
        }
        .task {
            // Charging 집중하면 랜덤 주기로 "찌릿" → 부화 +1~2% 보너스(A+). 실기기에서만 충전 감지됨.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 8...15)))
                guard battery.isCharging, session.isRunning else { continue }
                let applied = session.applyChargeBonus(fraction: Double.random(in: 0.01...0.02))
                guard applied > 0 else { continue }
                zapBonusPercent = max(1, Int((applied * 100).rounded()))
                zapFlash = true
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500)); zapFlash = false
                    try? await Task.sleep(for: .milliseconds(1300)); zapBonusPercent = nil
                }
            }
        }
    }

    // MARK: - 레이아웃 (아이폰·아이패드 세로 = 한 컬럼 / 아이패드 가로 = 좌우 2단)

    /// 한 컬럼. 아이폰에선 예전 배치 그대로(무대 상한 HomeLayout.stageBaseHeight). 공간이 모자라면 무대(알)가 먼저 줄어들고,
    /// 그래도 안 들어가면 스크롤된다 — 아래쪽 버튼이 잘리지 않게.
    private func singleColumnLayout(in size: CGSize) -> some View {
        // 좌우 여백: 아이폰·좁은 창은 예전 그대로(24), 아이패드 전체폭은 폭에 비례(가운데 몰림 방지).
        let margin = HomeLayout.horizontalMargin(forWidth: size.width)
        let isRegular = size.width >= HomeLayout.regularWidth
        // 넓은 창에선 섹션 사이를 벌려 세로로 고르게 퍼지게 한다(아이폰은 예전 간격).
        let gap = isRegular ? AppSpacing.sectionLoose : AppSpacing.element
        let columnWidth = size.width - margin * 2
        let stageMax = HomeLayout.stageMaxHeight(containerSize: CGSize(width: columnWidth, height: size.height))
        return FitOrScroll {
            VStack(spacing: 0) {
                header
                promoBanners
                Spacer(minLength: 0)
                if session.isIdle && hatchling == nil {
                    modeAndDurationSection
                }
                timerHeader(fontSize: HomeLayout.timerFontSize(forWidth: size.width))
                    .padding(.top, gap)
                dialogueBubble
                    .padding(.top, AppSpacing.elementTight)
                stage(maxHeight: stageMax)
                evolutionBadge
                revealCard
                Spacer(minLength: 0)
                if !hasCompanion && !session.isOnBreak { progressSection }
                controlButtons
                    .padding(.top, gap)
            }
            .padding(.horizontal, margin)
        }
        .frame(width: size.width, height: size.height)
    }

    /// 좌우 2단(넓은 가로 창). 왼쪽 = 말풍선 + 알/캐릭터, 오른쪽 = 타이머·진행도·컨트롤.
    private func sideBySideLayout(in size: CGSize) -> some View {
        let contentWidth = min(size.width, AppLayout.wideContentWidth) - AppSpacing.section * 2
        let columnWidth = (contentWidth - AppSpacing.sectionLoose) / 2
        let stageMax = HomeLayout.sideBySideStageMaxHeight(columnSize: CGSize(width: columnWidth, height: size.height))
        return VStack(spacing: 0) {
            header
            HStack(spacing: AppSpacing.sectionLoose) {
                VStack(spacing: 0) {
                    promoBanners   // 알 컬럼 맨 위(한 컬럼일 때와 같은 자리: 헤더 아래·알 위)
                    Spacer(minLength: 0)
                    dialogueBubble
                    stage(maxHeight: stageMax)
                    evolutionBadge
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)

                FitOrScroll {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        if session.isIdle && hatchling == nil {
                            modeAndDurationSection
                        }
                        timerHeader(fontSize: HomeLayout.timerFontSize(forWidth: size.width))
                            .padding(.top, AppSpacing.element)
                        revealCard
                        if !hasCompanion && !session.isOnBreak {
                            progressSection
                                .padding(.top, AppSpacing.section)
                        }
                        controlButtons
                            .padding(.top, AppSpacing.section)
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, AppSpacing.section)
        .readableWidth(AppLayout.wideContentWidth)
        .frame(width: size.width, height: size.height)
    }

    /// 알/캐릭터 무대. 남는 공간을 먼저 가져가되(layoutPriority) `maxHeight`에서 멈추고,
    /// 모자라면 stageMinHeight까지 줄어든다. 스크롤 폴백에선 최소 높이로 선다(ideal = min).
    private func stage(maxHeight: CGFloat) -> some View {
        GeometryReader { proxy in
            centerStage(height: proxy.size.height)
                .overlay(alignment: .topTrailing) {
                    if battery.isCharging && !bornEffect { chargeBadge.padding(6) }   // 알 옆 충전 표시
                }
                .overlay { if zapFlash { ZapBurstView().allowsHitTesting(false) } }    // 찌릿 스파크
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .frame(minHeight: HomeLayout.stageMinHeight,
               idealHeight: HomeLayout.stageMinHeight,
               maxHeight: maxHeight)
        .padding(.vertical, AppSpacing.elementTight)
        .reportsHatchRevealOrigin()   // 섬광이 알 자리에서 터지도록 좌표를 올린다
        .layoutPriority(1)
    }

    /// 안 산 유료 월드 배너(헤더 아래·알 위). 누르면 월드 버튼과 같은 흐름 → 구매 화면.
    private var promoBanners: some View {
        ForEach(World.forSale) { world in
            WorldPromoBanner(world: world, sessionIdle: session.isIdle,
                             hatching: bornEffect || revealFlash) { worldRequest = world }
        }
    }

    @ViewBuilder
    private var evolutionBadge: some View {
        if hasCompanion && !session.isOnBreak {
            EvolutionBadge(stage: companionStage)
                .animation(.easeInOut(duration: 0.3), value: companionStage)
        }
    }

    @ViewBuilder
    private var revealCard: some View {
        if justHatched, let hatchling {
            HatchRevealCard(creature: hatchling)
                .padding(.top, AppSpacing.elementTight)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    /// 알 옆 충전 표시. 평소 "Charging", 찌릿 순간엔 "+N%"로 바뀌며 강조.
    private var chargeBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: "bolt.fill").font(.caption2)
            Text(zapBonusPercent.map { String(localized: "+\($0)%") } ?? String(localized: "Charging")).font(.caption2.weight(.semibold))
        }
        .foregroundStyle(AppColor.eggAccent)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(theme.cardBackground)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(AppColor.eggAccent.opacity(0.5), lineWidth: AppSpacing.borderWidth))
        .scaleEffect(zapBonusPercent != nil ? 1.12 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: zapBonusPercent)
    }

    // MARK: - 상단 헤더

    /// 1줄: 제목 + 아이콘 3개. 2줄: 월드·New egg 캡슐(왼쪽 정렬).
    /// 캡슐을 제목 줄에 두면 긴 월드 이름(ja クリスマス 등)에서 SE(327pt)를 넘겨 제목·월드 이름이 줄바꿈됐다.
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.pixelStep * 2) {
            titleRow
            HStack(spacing: AppSpacing.elementTight) {
                // 어느 월드의 알을 키울지. 바꾸면 키우던 알·동료는 경고 후 리셋.
                WorldPicker(selection: worldBinding,
                            switchResets: hasCompanion || !session.isIdle,
                            locked: session.isCompleted || bornEffect,   // 부화·진화를 받기 전엔 못 바꾼다
                            reset: takeNewEgg,
                            request: $worldRequest)
                // 최종 진화 상태에선 집중이 끊김없이 이어지므로, 새 종을 받고 싶은 유저용 작은 "New egg" 토글.
                // 같은 "알 리셋" 캡슐이라 월드 옆에 둔다(설정 기어는 제목 줄에 그대로 — 세션 중에도 들어간다).
                if hasCompanion && companionStage >= Creature.maxEvolutionStage {
                    newEggButton
                }
            }
        }
        .padding(.top, AppSpacing.elementTight)
        // 집중 음악 켜고 끄기. 헤더는 세로·가로 두 레이아웃에 모두 있어 여기 붙인다(body 사슬엔 안 붙임).
        .background(FocusMusicDriver(isRunning: session.isRunning, world: world).id(world))
    }

    private var titleRow: some View {
        HStack(spacing: AppSpacing.element) {
            Text("Home")
                .font(AppFont.pageTitle)
                .foregroundStyle(theme.onPagePrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)   // 큰 글자 설정에서도 줄바꿈 대신 조금 줄인다
            Spacer()
            // 아이콘 3개는 한 묶음으로 조금 촘촘히(좁은 아이폰에서 헤더 폭 아끼기).
            HStack(spacing: AppSpacing.elementTight) {
                // 집중 음악: 끄기·곡 고르기·빠르기(설정 화면이 아니라 여기서 바로).
                FocusMusicMenu(world: world)
                    .id(world)
                // 배경은 설정까지 안 들어가고 그 자리에서 바꾼다(세션 중에도).
                Button { showThemes = true } label: {
                    Image(systemName: "paintbrush.pointed")
                        .font(.title3)
                        .foregroundStyle(theme.onPageSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Theme"))
                .popover(isPresented: $showThemes) { ThemeQuickPicker() }
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.title3)
                        .foregroundStyle(theme.onPageSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// 헤더 둘째 줄 소형 "Get new egg" 토글(최종 진화 시 노출, 월드 캡슐 옆).
    private var newEggButton: some View {
        Button { showNewEggConfirm = true } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.caption2)
                Text("New egg")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(AppColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(theme.cardBackground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 모드 선택 + 집중 시간 칩 (idle일 때만)

    private var modeAndDurationSection: some View {
        VStack(spacing: AppSpacing.elementTight) {
            modeToggle
            if session.mode == .free {
                HStack(spacing: 8) {
                    durationChip
                    luckHelpButton
                }
            } else {
                // 규칙 문장이 길어 잘리므로 "?" 버튼으로 접고, 탭하면 전체를 카드로 보여준다.
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showPomodoroInfo = true }
                } label: {
                    HStack(spacing: 6) {
                        Text("Pomodoro rules")
                            .font(AppFont.cardTitle)
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 18))
                    }
                    .foregroundStyle(theme.onPageSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("How Pomodoro works"))
            }
        }
    }

    /// 일반 / Pomodoro 세그먼트 토글.
    private var modeToggle: some View {
        HStack(spacing: 0) {
            ForEach(TimerMode.allCases, id: \.self) { m in
                let selected = session.mode == m
                Button { session.mode = m } label: {
                    Text(m == .free ? String(localized: "mode.normal", defaultValue: "Timer") : String(localized: "Pomodoro"))
                        .font(AppFont.cardTitle.weight(selected ? .bold : .regular))
                        .foregroundStyle(selected ? AppColor.pageBackground : AppColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(selected ? AppColor.eggAccent : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(theme.cardBackground)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
        .frame(maxWidth: 220)
        .animation(.easeInOut(duration: 0.2), value: session.mode)
    }

    /// 집중 시간 선택 칩(일반 모드 전용).
    private var durationChip: some View {
        Menu {
            ForEach(durationOptions, id: \.seconds) { opt in
                Button(opt.label) { session.plannedSeconds = opt.seconds }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "leaf").font(.caption)
                Text(selectedDurationLabel).font(AppFont.cardTitle)
                Image(systemName: "chevron.down").font(.caption2)
            }
            .foregroundStyle(AppColor.textBody)
            .padding(.horizontal, AppSpacing.elementTight)
            .padding(.vertical, 7)
            .background(theme.cardBackground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
        }
    }

    // MARK: - 중앙 무대 (알 ↔ 부화한 캐릭터)

    /// 부화한 동료가 화면에 있는지(부화 후 알 자리를 영구히 차지하고 집중 세션 내내 유지·진화).
    private var hasCompanion: Bool { hatchling != nil }

    /// 지금 부화에 쓰는 월드(소유 확인을 거친 값).
    private var world: World { World.resolved(worldRaw, owns: pro.owns) }

    /// 월드 전환의 단일 길(월드 메뉴·상점·배너 모두 WorldPicker를 거쳐 여기로 온다).
    /// 부화 버스트 중엔 거절 — 그사이 바꾸면 이전 월드 동료가 새 월드에 남는다(takeNewEgg와 같은 조건).
    private var worldBinding: Binding<World> {
        Binding(get: { world }, set: { if !bornEffect { worldRaw = $0.rawValue } })
    }
    /// 방금 부화해 쉬는 중(축하 카드·탄생 문구 노출 — 집중 중에는 숨김).
    private var justHatched: Bool { hatchling != nil && session.isIdle }

    /// 현재 동료의 진화 단계(부화 후 Done한 집중 세션 수로 파생, 0…max).
    private var companionStage: Int {
        guard let h = hatchling else { return 0 }
        return h.evolutionStage(completedSessionsSinceHatch: history.completedSessions(forCompanion: h.id))
    }

    /// 타이머 아래 부제(진화/부화 연출 우선, 그 외 상태 문구). 두 번째 값은 골드 강조 여부.
    private var headerSubtitle: (text: String, highlight: Bool) {
        let name = hatchling?.name ?? ""
        if let s = justEvolvedStage {
            return s >= Creature.maxEvolutionStage
                ? (String(localized: "\(name) reached its final form! ✨"), true)
                : (String(localized: "\(name) evolved! (\(s)/\(Creature.maxEvolutionStage))"), true)
        }
        if justHatched { return (String(localized: "\(name) hatched! 🎉"), true) }
        return (session.statusText, false)
    }

    @ViewBuilder
    private func centerStage(height: CGFloat) -> some View {
        if bornEffect {
            HatchBurstView(height: height, world: world)   // 부화 버스트 재생 중(알도 몬스터도 아님) → 끝나면 몬스터 노출
        } else if session.isOnBreak {
            BreakView(scene: breakScene, height: height)
                .transition(.scale.combined(with: .opacity))
        } else if let hatchling {
            // 부화 후엔 idle/집중 무관하게 캐릭터가 알 자리를 유지(집중 세션 Done마다 단계 진화).
            HatchedCenter(creature: hatchling, stage: companionStage, height: height,
                          reactionTrigger: creatureReaction)
                .id("\(hatchling.id.uuidString)-\(companionStage)")   // 캐릭터·단계 바뀔 때마다 등장(진화) 연출 재생
                .transition(.scale(scale: 0.6).combined(with: .opacity))
                .onTapGesture {
                    creatureReaction += 1                                   // 탭하면 폴짝
                    if pokes.register(at: .now) {                           // 연타하면 성격대로 투덜
                        dialogue.fire(.pestered, speaker: .creature(hatchling.personality))
                    }
                }
        } else {
            EggView(stageIndex: session.stageIndex, height: height, world: world)   // 첫 부화 전까지만(진행도 → 그릇 6단계)
                .transition(.opacity)
        }
    }

    // MARK: - 캐릭터 말풍선 (Feature 4)

    @ViewBuilder
    private var dialogueBubble: some View {
        // 말풍선(아래 꼬리로 알/캐릭터를 가리킴). 집중 방해 없게 은은한 카드톤 + 최대 2줄.
        // 레이아웃 점프 방지를 위해 최소 높이를 확보하고, 대사 유무로 내용만 토글.
        ZStack {
            if let line = dialogue.currentLine {
                Text(line.text)
                    .font(AppFont.dialogue)
                    .foregroundStyle(AppColor.textBody)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 16)          // 꼬리 공간 확보
                    .background(BubbleShape().fill(theme.cardBackground))
                    .overlay(BubbleShape().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .id(line.id)
            }
        }
        .frame(minHeight: 60)   // 한 줄 대사 높이(글자 15pt + 위아래 여백) — 대사가 사라져도 레이아웃이 안 튄다
        .animation(.easeInOut(duration: 0.25), value: dialogue.currentLine?.id)
        .onChange(of: dialogue.currentLine?.id) { _, id in
            // 이벤트 반응: 말풍선이 뜰 때(시작·마일스톤·복귀 등) 동료도 폴짝. 알 단계엔 동료 뷰가 없어 무시된다.
            // body의 긴 수식어 사슬에 두면 타입 체크 시간 초과 → 말풍선 뷰에 붙인다.
            if id != nil { creatureReaction += 1 }
        }
    }

    // MARK: - 타이머 표시

    /// - Parameter fontSize: 타이머 글자 크기(HomeLayout.timerFontSize). 아이폰은 AppFont.timer 그대로.
    private func timerHeader(fontSize: CGFloat) -> some View {
        VStack(spacing: AppSpacing.elementTight) {
            Text(session.timerDisplay)
                .font(AppFont.timer(size: fontSize))
                .foregroundStyle(theme.onPagePrimary)
                .monospacedDigit()
                .opacity(justHatched || justEvolvedStage != nil ? 0.3 : 1)
            Text(headerSubtitle.text)
                .font(AppFont.body)
                .foregroundStyle(headerSubtitle.highlight ? theme.onPageAccent : theme.onPageSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)   // 무대(알)가 공간을 먼저 가져가도 문구가 잘리지 않게
        }
    }

    // MARK: - Hatch progress (6단계 스텝퍼)

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.elementTight) {
            HStack {
                Text("Hatch progress")
                    .font(AppFont.cardTitle)
                    .foregroundStyle(theme.onPageSecondary)
                Spacer()
                Text(session.stageCaption)
                    .font(AppFont.cardTitle)
                    .foregroundStyle(theme.onPageSecondary)
            }
            StageStepper(current: session.stageIndex, total: EggState.visualStages)
        }
    }

    /// 집중 시간 칩 옆 도움말 "?" 버튼 — 중앙 카드형 보상 안내를 연다.
    private var luckHelpButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showLuckCard = true }
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 18))
                .foregroundStyle(theme.onPageSecondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("About focus rewards"))
    }

    private func dismissLuckCard() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) { showLuckCard = false }
    }

    private func dismissPomodoroInfo() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) { showPomodoroInfo = false }
    }

    /// 포모도로 규칙 안내 카드("?" 버튼). 잘리던 전체 캡션을 여기서 다 보여준다. 스크림 탭·CTA로 닫힘.
    private var pomodoroInfoModal: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { dismissPomodoroInfo() }

            // 짧은 창(아이패드 Split View·가로)에서 카드가 잘리면 버튼이 사라진다 → 넘치면 스크롤.
            FitOrScroll {
                VStack(spacing: AppSpacing.element) {
                    Image(systemName: "timer")
                        .font(.system(size: 40))
                        .foregroundStyle(AppColor.eggAccent)
                    Text("How Pomodoro works")
                        .font(AppFont.screenTitle)
                        .foregroundStyle(AppColor.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(pomodoroCaption)
                        .font(AppFont.body)
                        .foregroundStyle(AppColor.textBody)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    PrimaryButton("Got it") { dismissPomodoroInfo() }
                        .padding(.top, AppSpacing.elementTight)
                }
                .padding(AppSpacing.section)
            }
            .frame(maxWidth: 320)
            .background(theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius)
                .stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
            .padding(AppSpacing.section)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    /// 중앙 카드형 보상 안내(첫 실행 1회 + "?" 버튼). 스크림 탭 또는 CTA로 닫힘. 결과 중심 문구.
    private var luckCardModal: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { dismissLuckCard() }

            // 짧은 창(아이패드 Split View·가로)에서 카드가 잘리면 버튼이 사라진다 → 넘치면 스크롤.
            FitOrScroll {
                VStack(spacing: AppSpacing.element) {
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [AppColor.eggAccent.opacity(0.28), .clear],
                                                 center: .center, startRadius: 2, endRadius: 72))
                            .frame(width: 132, height: 132)
                        Image("ChickenSmartStage1Idle")   // 너드 닭(Bookworm Hen) 히어로
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 100)
                    }
                    Text("Focus longer, luckier hatches")
                        .font(AppFont.screenTitle)
                        .foregroundStyle(AppColor.textPrimary)
                        .multilineTextAlignment(.center)
                    Text("The longer you focus in one session, the better your odds of hatching a rarer friend.")
                        .font(AppFont.body)
                        .foregroundStyle(AppColor.textBody)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: AppSpacing.elementTight) {
                        luckOddsPill("25 min", "Base", filled: 1)
                        luckOddsPill("50 min", "Higher", filled: 2)
                        luckOddsPill("75 min+", "Best", filled: 3)
                    }
                    .padding(.top, 2)
                    PrimaryButton("Let's focus") { dismissLuckCard() }
                        .padding(.top, AppSpacing.elementTight)
                }
                .padding(AppSpacing.section)
            }
            .frame(maxWidth: 320)
            .background(theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius)
                .stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
            .padding(AppSpacing.section)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    /// 확률 상승을 시각화하는 작은 pill(시간 + 채워진 점 + 라벨).
    private func luckOddsPill(_ time: LocalizedStringKey, _ label: LocalizedStringKey, filled: Int) -> some View {
        VStack(spacing: 5) {
            Text(time)
                .font(AppFont.cardTitle)
                .foregroundStyle(AppColor.textPrimary)
            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(i < filled ? AppColor.eggAccent : theme.cardBorder)
                        .frame(width: 5, height: 5)
                }
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.elementTight)
        .background(AppColor.pageBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - 컨트롤 (상태별)

    @ViewBuilder
    private var controlButtons: some View {
        VStack(spacing: AppSpacing.elementTight) {
            if session.isOnBreak {
                PrimaryButton("Skip") { session.skipBreak() }
                DangerButton("Stop") { session.stop() }
            } else {
                switch session.phase {
                case nil:
                    if hatchling != nil {
                        // 부화 후: 동료를 유지한 채 집중을 이어가거나(진화), New egg을 받아 다른 종 수집.
                        PrimaryButton("Keep focusing") { beginFocus() }       // 캐릭터 유지(알 X)
                        SecondaryButton("Get new egg") { takeNewEgg() }  // 알만 리셋(컬렉션은 유지)
                    } else {
                        PrimaryButton("Start") { beginFocus() }
                    }
                case .running:
                    PrimaryButton("Pause") { session.pause() }
                    DangerButton("Stop") { session.stop() }
                case .paused:
                    PrimaryButton("Keep focusing") { session.resume() }
                    DangerButton("Stop") { session.stop() }
                case .completed:
                    PrimaryButton("Reveal") { handleCompletion() }
                }
            }
        }
        .padding(.bottom, AppSpacing.element)
        // HomeView.body 사슬은 타입체커 한계라 세션 상태를 그리는 이 뷰에 붙인다(CLAUDE.md 2026-10-23).
        .onChange(of: session.isIdle) { _, idle in
            if idle && !session.endedByGivingUp { requestReviewSoon() }   // 집중 도중 Stop(포기) 직후엔 묻지 않는다
        }
    }
}

/// 들어가면 그대로, 안 들어가면 세로 스크롤로 보여준다.
/// 평소(아이폰 등)엔 스크롤 없이 예전 배치 그대로이고, 짧은 창에서만 스크롤이 생겨 아래쪽이 잘리지 않는다.
private struct FitOrScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView(.vertical) { content }
                .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// 부화 직후 알 자리를 대체해 표시되는 생명체. 등장 시 글로우 버스트 + 스파클로 "부화 순간"을 연출한다.
private struct HatchedCenter: View {
    @Environment(\.appTheme) private var theme
    let creature: Creature
    /// 진화 단계(0…max). 단계가 높을수록 글로우가 강해져 "성장한 느낌"을 준다.
    var stage: Int = 0
    var height: CGFloat = 240
    /// 바뀔 때마다 한 번 폴짝(`AnimatedCreatureView.reactionTrigger`).
    var reactionTrigger = 0
    @State private var appeared = false
    @State private var burst = false

    /// 스파클이 퍼지는 방향(8방향).
    private let sparkAngles: [Double] = stride(from: 0, to: 360, by: 45).map { $0 }

    /// 단계에 따른 글로우 가중(0단계 1.0 → 최종 단계로 갈수록 진해짐).
    private var stageGlow: Double { 1.0 + Double(stage) * 0.25 }

    var body: some View {
        ZStack {
            // 등급색 글로우(등장 시 한 번 확 퍼짐, 진화 단계가 높을수록 강해짐).
            Circle()
                .fill(
                    RadialGradient(
                        colors: [creature.rarity.color.opacity(min((burst ? 0.45 : 0.28) * stageGlow, 0.7)), .clear],
                        center: .center, startRadius: 4, endRadius: height * (burst ? 0.7 : 0.55)
                    )
                )
                .frame(width: height * 1.3, height: height * 1.3)
                .blendMode(theme.glowBlendMode)
                .animation(.easeOut(duration: 0.6), value: burst)

            // 스파클 버스트.
            ForEach(Array(sparkAngles.enumerated()), id: \.offset) { _, angle in
                Image(systemName: "sparkle")
                    .font(.system(size: 12))
                    .foregroundStyle(creature.rarity.color)
                    .offset(x: cos(angle * .pi / 180) * (burst ? height * 0.55 : 0),
                            y: sin(angle * .pi / 180) * (burst ? height * 0.55 : 0))
                    .opacity(burst ? 0 : 1)
                    .scaleEffect(burst ? 1.4 : 0.2)
                    .animation(.easeOut(duration: 0.7), value: burst)
            }

            // 진화 단계별 아트 + idle/action 2프레임 모션(에셋이 없는 종은 기존 이미지로 폴백).
            AnimatedCreatureView(base: creature.displayImageName(stage: stage), stage: stage,
                                 reactionTrigger: reactionTrigger)
                .frame(height: height * 0.82)
                .scaleEffect(appeared ? 1 : 0.4)
                .rotationEffect(.degrees(appeared ? 0 : -8))
                .animation(.spring(response: 0.55, dampingFraction: 0.55), value: appeared)
        }
        .frame(height: height)
        .onAppear {
            appeared = true
            burst = true
        }
        .accessibilityLabel(Text("\(creature.rarity.label) \(creature.name)"))
    }
}

/// 부화한 생명체의 이름·등급 카드(중앙 무대 아래 인라인). 모달 대신 화면에 머문다.
private struct HatchRevealCard: View {
    @Environment(\.appTheme) private var theme
    let creature: Creature

    var body: some View {
        VStack(spacing: 4) {
            Text(creature.name)
                .font(AppFont.screenTitle)
                .foregroundStyle(AppColor.textPrimary)
            Text(creature.rarity.label)
                .font(AppFont.cardTitle)
                .foregroundStyle(creature.rarity.color)
            Text("Keep focusing to evolve ✨")
                .font(AppFont.body)
                .foregroundStyle(AppColor.textSecondary)
            Text("Added to your collection")
                .font(AppFont.body)
                .foregroundStyle(AppColor.textSecondary)
                .padding(.top, 2)
        }
        .padding(.horizontal, AppSpacing.element)
        .padding(.vertical, AppSpacing.elementTight)
        .frame(maxWidth: .infinity)
        .background(theme.cardBackground)
        .overlay(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius)
            .stroke(creature.rarity == .legendary ? AppColor.eggAccent : theme.cardBorder,
                    lineWidth: creature.rarity == .legendary ? 1.5 : AppSpacing.borderWidth))
        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius))
    }
}

/// 포모도로 On a break앙 화면. 따뜻한 톤의 휴식 안내.
private struct BreakView: View {
    @Environment(\.appTheme) private var theme
    let scene: BreakScene
    var height: CGFloat = 240

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [AppColor.eggAccent.opacity(0.16), .clear],
                                     center: .center, startRadius: 4, endRadius: height * 0.6))
                .frame(width: height * 1.3, height: height * 1.3)
                .blendMode(theme.glowBlendMode)

            VStack(spacing: AppSpacing.elementTight) {
                BreakSceneView(scene: scene)
                    .frame(height: height * 0.62)   // 비율 유지(scaledToFit), 아래 문구 자리 확보
                Text(caption)
                    .font(AppFont.cardTitle)
                    .foregroundStyle(theme.onPageSecondary)
            }
        }
        .frame(height: height)
        .accessibilityLabel(Text("On a break"))
    }

    private var caption: String {
        switch scene {
        case .coffee:  return String(localized: "Coffee break ☕")
        case .nap:     return String(localized: "Rest up 💤")
        case .stretch: return String(localized: "Stretch it out 🌱")
        }
    }
}

/// 6단계 부화 진행 스텝퍼. 채워진 단계는 골드 점, 사이는 연결선.
private struct StageStepper: View {
    @Environment(\.appTheme) private var theme
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Circle()
                    .fill(i <= current ? AppColor.eggAccent : theme.cardBorder)
                    .frame(width: i == current ? 12 : 9, height: i == current ? 12 : 9)
                if i < total - 1 {
                    Rectangle()
                        .fill(i < current ? AppColor.eggAccent : theme.cardBorder)
                        .frame(height: 2)
                }
            }
        }
    }
}

private struct BubbleShape: Shape {
    var radius: CGFloat = 14
    var tailWidth: CGFloat = 14
    var tailHeight: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let body = CGRect(x: rect.minX, y: rect.minY,
                          width: rect.width, height: max(0, rect.height - tailHeight))
        p.addRoundedRect(in: body, cornerSize: CGSize(width: radius, height: radius))
        let cx = rect.midX
        p.move(to: CGPoint(x: cx - tailWidth / 2, y: body.maxY - 0.5))
        p.addLine(to: CGPoint(x: cx, y: rect.maxY))
        p.addLine(to: CGPoint(x: cx + tailWidth / 2, y: body.maxY - 0.5))
        p.closeSubpath()
        return p
    }
}

/// 충전 "찌릿" 스파크. 알 주위로 번개 심볼이 확 퍼지며 한 번 재생.
private struct ZapBurstView: View {
    @State private var burst = false
    private let angles = stride(from: 0, to: 360, by: 60).map { Double($0) }

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [AppColor.eggAccent.opacity(burst ? 0 : 0.35), .clear],
                                     center: .center, startRadius: 4, endRadius: 120))
                .frame(width: 200, height: 200)
            ForEach(Array(angles.enumerated()), id: \.offset) { _, a in
                Image(systemName: "bolt.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(AppColor.eggAccent)
                    .offset(x: cos(a * .pi / 180) * (burst ? 105 : 15),
                            y: sin(a * .pi / 180) * (burst ? 105 : 15))
                    .opacity(burst ? 0 : 1)
                    .scaleEffect(burst ? 1.3 : 0.4)
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.45)) { burst = true } }
    }
}

#Preview("초기 알") {
    HomeView(session: .preview(progress: 0))
        .environment(ProAccess())
        .preferredColorScheme(.dark)
}

#Preview("부화 임박") {
    HomeView(session: .preview(progress: 0.95))
        .environment(ProAccess())
        .preferredColorScheme(.dark)
}

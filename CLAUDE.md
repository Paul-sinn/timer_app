# 알아둬야할것

본 개발자는 아직 초보개발자라 어려운단어나 생소한 단어 혹은 coding agent 만 아는 단어들에대해 잘모른다 그러니 초등학생한테 설명하듯이 쉬운풀이나 설명을 간략하게 덧붙여서 대답해라.
초보개발자인만큼 배우고싶은게많다, 그러니 내가 개발을진행하면서 계속배울수있게 내가 질문을하면 간략하고 쉽게 설명을해야한다.

# 프로젝트: Hatcho (알 부화 집중 타이머)

집중 세션을 완주하면 알이 부화해 생명체를 얻고, 이어서 집중할수록 그 생명체가 진화하는 iOS 앱.
**앱 표시명(App Store·홈화면)은 `Hatcho`** (CFBundleDisplayName, 유저노출 이름의 단일 출처 — 새 유저노출 문자열은 "Hatcho"로).
Xcode 타깃/코드베이스 이름은 `Eggtimer`, 번들 ID는 `com.paulsin.hatchly` (둘 다 그대로 유지 — 바꾸면 유저 데이터 컨테이너가 갈린다).

상세 설계는 `docs/` 참조: `PRD.md`(요구사항) · `ARCHITECTURE.md`(구조) · `ADR.md`(결정 기록) · `UI_GUIDE.md`(디자인 토큰) · `FEATURE_DESIGN.md` · `DIALOGUE_SYSTEM.md`.

## 기술 스택
- Swift 5 언어 모드 / SwiftUI, 배포 타깃 iOS 26.5
- SwiftData (로컬 영속) + Supabase (Auth·Postgres 미러, 로그인 시에만)
- 로그인: Apple Sign In + Google Sign-In
- 테스트: Swift Testing(`@Test`, EggtimerTests) / XCUITest(EggtimerUITests)
- 빌드 설정: `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`

## 디렉토리
```
ios/Eggtimer/
├── App/           # RootView(4탭 TabView), RootTab
├── DesignSystem/  # AppColor · AppFont · AppSpacing (색/폰트/간격 단일 출처)
├── Models/        # Creature · CreatureSpecies · Rarity · FocusSession · @Model 레코드
├── Components/    # 공용 버튼·카드·행
├── Features/      # Home · Collection · Progress · MyPage · Settings · Onboarding · Dialogue · Review
├── Services/      # Auth · Supabase · Sync · Notifier · AppSettings
├── Resources/     # 캐릭터 렌더링(CreatureArt/CreatureImage/AnimatedCreatureView) · Localizable.xcstrings
├── Stats/         # StatsEngine (통계 순수 로직)
└── Mock/          # CollectionStore · FocusHistoryStore (SwiftData 래퍼)
images/            # 원본 아트(앱 번들 아님). 런타임 에셋은 Assets.xcassets에 파생본으로 넣는다.
audio/             # 소리 원본(앱 번들 아님). 파생본은 Resources/Sounds/ (scripts/make_sounds.py)
```

## 아키텍처 규칙
- CRITICAL: **Xcode 프로젝트는 `PBXFileSystemSynchronizedRootGroup`(objectVersion 77)이다.** `Eggtimer/` 아래에 파일을 만들면 타깃에 자동 포함된다 — `project.pbxproj`를 손으로 고치지 말 것(충돌·손상 위험).
- CRITICAL: 색·폰트·간격은 `AppColor`/`AppFont`/`AppSpacing`만 사용. 뷰에 하드코딩 금지.
- CRITICAL: **배경 테마(`AppTheme`)가 colorScheme을 정한다** — 파스텔 테마만 `.light`(상태바가 어두워짐), 나머지 `.dark`. 카드·탭바·카드 안 글자는 테마와 무관하게 **다크 고정**(`AppColor`). **페이지 배경 위에 바로 놓이는 글자**만 `@Environment(\.appTheme)`의 `theme.onPage*`를 쓴다(대비 4.5:1은 `AppThemeTests`가 강제). 새 화면 루트 배경은 `ThemedBackground()`(예외: 월드 구매 시트 `WorldPackSheet`는 테마와 무관하게 다크 고정 `AppColor.pageBackground`).
- CRITICAL: 확률·등급·진화 규칙의 단일 출처는 `CreatureSpecies`/`Creature`. 화면에서 재구현하지 말 것.
- 네트워크·데이터 레이어 타입은 `nonisolated`로 선언해 MainActor 격리 전파를 끊는다(`SyncMerge`, `SupabaseService` 참고).
- 순수 로직(통계·머지·추첨·에셋 해석)은 뷰에서 분리해 유닛 테스트 가능하게 유지.

## 캐릭터 아트 파이프라인
- 원본 PNG: `images/final-character/{character}/{character}_stage{1-3}_{idle|action}.png` (941×1672, 배경 불투명). **원본은 손대지 않는다.**
- 런타임 에셋: 배경 제거 + **캐릭터별 공통 캔버스에 bottom-center 배치**한 파생본을 `Assets.xcassets/{변형}Stage{1-3}{Idle|Action}.imageset`에 넣는다. 한 캐릭터의 6프레임은 캔버스 크기가 같아야 프레임/단계 전환에서 튀지 않는다(`CreatureArtTests`가 강제).
- 화면은 에셋명을 직접 쓰지 말고 **`CreatureArt`(해석) + `AnimatedCreatureView`(렌더)** 를 거친다.
- 애니메이션 세트가 없는 종(`Chicken1`·슬라임 등)은 `CreatureArt.animatedAssetName`이 nil을 주고 기존 단일 이미지로 폴백한다.
- 픽셀아트는 `.interpolation(.none)`, 프레임 교체엔 `.transaction { $0.animation = nil }`로 크로스페이드를 차단한다.
- 크리스마스 펭귄 4종은 사용자 제작 팩(`images/final-character/_penguin_pack/`)이라 자세가 3개: `…Action2`(윙크)가 더 있고 A→B→A→C로 돈다(`CreatureArt.secondActionAssetName`). 원본이 이미 투명·정렬돼 있어 `make_christmas_assets.py`가 배경 제거 없이 9장을 같은 상자로 자른다.

## 소리 파이프라인
- 원본: `audio/source/`(Higgsfield 생성 mp3 + 크리스마스 합성 flac, 앱 번들 아님, 출처·프롬프트는 `audio/README.md`). **원본은 손대지 않는다.**
- 파생본: `scripts/make_sounds.py`가 잘라 다듬어 `ios/Eggtimer/Resources/Sounds/`에 쓴다. 효과음 = 무압축 CAF(지연 없음), 음악 = AAC m4a.
- 재생: 효과음 `SoundPlayer`(+ 규칙 `SoundEffect`), 집중 음악 `FocusMusic`(AVAudioEngine 버퍼 루프 = 이음매 끊김 없음). 곡 목록은 월드마다 `World.focusMusicTracks`(고른 곡은 월드별 `AppSettings.focusMusicTrackKey`, 빠르기 `focusMusicTempoKey` → `AVAudioUnitTimePitch`). 켜기·곡·빠르기 메뉴는 홈 헤더 `FocusMusicMenu`(설정 화면엔 없음).
- CRITICAL: 오디오 세션을 iOS 기본값(`.soloAmbient`)으로 두지 말 것 — 유저가 듣던 음악이 끊긴다. 효과음은 `.ambient`, 집중 음악은 `.playback + .mixWithOthers`(`AppAudioSession`).
- 설정 키: `AppSettings.soundEffectsKey`(기본 켬) · `focusMusicKey`(기본 끔). 새 소리는 반드시 이 스위치를 따른다(예외: 구매 화면 음악 미리 듣기 `PreviewPlayer` — 유저가 직접 누른 재생이라 스위치와 무관).
- `HomeView.body` 사슬에 `.onChange`를 더하지 말 것(타입체커 한계). 음악은 헤더에 붙인 `FocusMusicDriver`가 켜고 끈다.

## 데이터 영속/마이그레이션 (CRITICAL — 유저 데이터 보호)
영속 데이터: SwiftData `@Model` `HatchedCreatureRecord`(부화 이력) / `FocusSessionRecord`(집중 이력). 로그인 시 Supabase 미러(추가 백업·기기간 동기화). 비로그인은 로컬만(기기 백업엔 포함).
- CRITICAL: `@Model` 필드를 **이름변경/삭제/타입변경 금지**. 하면 자동 lightweight 마이그레이션 실패 → 앱 업데이트 시 유저 데이터 소실/크래시.
- CRITICAL: 필드 추가는 **옵셔널 또는 기본값**으로만(lightweight 호환). 그 외 스키마 변경은 반드시 `VersionedSchema` + `SchemaMigrationPlan`을 작성하고 구버전 데이터로 마이그레이션 테스트 후 릴리스.
- CRITICAL: 동기화/머지는 **id 기준 idempotent 합집합**만(기존 로직 유지). 원격 데이터로 로컬을 통째 덮어쓰지 말 것.
- 진화 단계 등 파생값은 저장하지 말고 이력에서 계산(스키마 안정성↑). 새 영속 필드는 신중히.

## 개발 프로세스
- CRITICAL: 새 기능 구현 시 반드시 테스트를 먼저 작성하고, 테스트가 통과하는 구현을 작성할 것 (TDD)
- 커밋 메시지는 conventional commits 형식을 따를 것 (feat:, fix:, docs:, refactor:)

## 명령어
```bash
cd ios
SIM='platform=iOS Simulator,name=iPhone 17 Pro'

# 빌드
xcodebuild build -project Eggtimer.xcodeproj -scheme Eggtimer -destination "$SIM"

# 유닛 테스트만 (UITest는 시뮬레이터 런치가 불안정해 기본적으로 제외)
xcodebuild test -project Eggtimer.xcodeproj -scheme Eggtimer -destination "$SIM" \
  -only-testing:EggtimerTests -resultBundlePath /tmp/res.xcresult

# 실패 사유 확인 (추측 금지)
xcrun xcresulttool get test-results summary --path /tmp/res.xcresult
```

검수용 환경변수 훅(둘 다 DEBUG 전용, 프로덕션 UI에 진입 버튼 없음):
- `START_TAB` — 시작 탭 지정
- `CREATURE_GALLERY=1` — 캐릭터 아트 갤러리(5종 × 3단계 × idle/action)로 진입
  `SIMCTL_CHILD_CREATURE_GALLERY=1 xcrun simctl launch <device> com.paulsin.hatchly`
- `DEMO_SEED=1` — 스토어 스크린샷용 데모 데이터(도감 12/12 + 30일 세션) 주입. 고정 id라 반복해도 중복 없음
  스샷 예: `SIMCTL_CHILD_START_TAB=collection SIMCTL_CHILD_DEMO_SEED=1 xcrun simctl launch <device> com.paulsin.hatchly -AppleLanguages "(en)" -hasSeenOnboarding YES -home.seenFocusLuckTip YES`
  (갓 부팅한 시뮬은 첫 렌더가 5초+ 걸린다 → 화면 픽셀이 흰색이 아닐 때까지 기다렸다 찍을 것)

## 실수/실패 기록 (Claude 자기교정 로그)
> 규칙: 실수하거나 실패할 때마다 여기에 한 줄 추가한다. (증상 → 원인 → 교훈)

- **2026-06-11 · `plannedSeconds` didSet 무한재귀(SIGSEGV)**
  - 증상: 모든 SessionManagerTests가 0.000초에 동반 실패, 시뮬레이터 "Eggtimer 예상치 못하게 종료" 반복.
  - 원인: `var plannedSeconds { didSet { plannedSeconds = oldValue } }` — didSet 안에서 자기 대입 → 무한재귀 → 스택오버플로.
  - 교훈: 프로퍼티 setter에서 같은 프로퍼티에 대입 금지. 가드는 백킹 스토어 + computed setter로.

- **2026-06-11 · 크래시 원인을 로그 안 보고 추측해 시간 낭비**
  - 증상: 테스트가 "crashed"로 실패할 때 "시뮬레이터 불안정/dual-container"라고 여러 번 잘못 추측하며 재시도(시뮬레이터 churn 유발, 사용자 불편).
  - 원인: `~/Library/Logs/DiagnosticReports/*.ips` 크래시 리포트(시그널·백트레이스)를 먼저 안 읽음.
  - 교훈: 테스트/앱이 crash로 실패하면 **추측 전에 .ips 크래시 리포트의 시그널+백트레이스부터 확인**한다. (`xcresulttool get test-results summary/tests` 로 실제 실패 사유 먼저 확인)

- **2026-06-11 · SwiftData in-memory 스토어 fetch가 SIGTRAP**
  - 증상: 유닛 테스트에서 `ModelContainer(isStoredInMemoryOnly: true)` + `context.fetch`가 트랩(`try?`로 안 잡힘). 실제 앱(온디스크)은 정상.
  - 원인: iOS 26 시뮬레이터에서 in-memory 스토어 fetch 트랩.
  - 교훈: SwiftData 테스트는 in-memory 대신 **온디스크 임시 스토어(고유 URL)** 사용. `try?`는 trap을 못 잡는다.

- **2026-06-11 · SwiftData fetch가 Swift Testing 컨텍스트에서 SIGTRAP (테스트 불가)**
  - 증상: `CollectionStore.init`의 `context.fetch`가 유닛 테스트에서 트랩. 온디스크로 바꿔도 동일. 단, **실제 앱 런치 경로의 동일 fetch는 정상**.
  - 원인: SwiftData ModelContext fetch가 Swift Testing(@Sendable/Task) 실행 컨텍스트와 안 맞음(iOS 26 시뮬레이터). 코드 버그 아님.
  - 교훈: SwiftData "컨테이너+fetch" 통합은 Swift Testing 유닛 테스트로 검증하지 말 것. 매핑 등 순수 로직만 단위 테스트하고, 컨테이너 경로는 실제 앱 실행으로 검증. (XCTest UI/통합 테스트는 별도 고려)

- **2026-06-11 · 멈춘 빌드/테스트를 kill -9 남발 → 빌드 산출물/결과번들 손상**
  - 증상: `swiftStdLibTool` 행으로 보여 반복 kill → DerivedData/result bundle 손상(`mkstemp: No such file or directory`).
  - 교훈: 행으로 보여도 성급히 kill 말 것. 필요하면 DerivedData 클린 + `-resultBundlePath`를 깨끗한 경로로 지정.

- **2026-06-11 · @MainActor 클래스의 deinit에서 격리 프로퍼티 접근 → 컴파일 에러**
  - 증상: AuthService(`@Observable @MainActor`)에서 `deinit { observationTask?.cancel() }`가 "main actor-isolated property can not be referenced from a nonisolated context"로 빌드 실패.
  - 원인: 프로젝트가 `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`라 타입이 기본 MainActor 격리되는데, deinit은 nonisolated → 격리 저장 프로퍼티 접근 불가.
  - 교훈: 격리 클래스 deinit에서 격리 상태 만지지 말 것. 무한 AsyncStream 구독은 **루프 안에서 self를 약참조**(`guard let self else { break }`)해 self 해제 시 자연 종료시키면 task 저장·deinit 취소가 불필요. 네트워크/데이터 레이어 타입은 `nonisolated`로 선언해 MainActor 격리 전파를 끊는다(기본격리 경고도 해소).

- **2026-06-12 · 명시적 `@MainActor` 클래스를 init 기본인자로 생성 → 컴파일 에러**
  - 증상: `init(auth: AuthService = AuthService())`가 "call to main actor-isolated initializer in a synchronous nonisolated context"로 실패. 단, `EggtimerApp.init`(MainActor) 안에서 직접 `AuthService()` 생성은 정상.
  - 원인: 기본인자 식은 호출부의 nonisolated 맥락에서 평가됨. 명시적 `@MainActor` 타입의 init은 MainActor 격리라 기본인자 위치에서 호출 불가. (추론 MainActor인 `CollectionStore()`는 통과 — 비대칭)
  - 교훈: 명시적 `@MainActor` 의존성은 init 기본인자로 두지 말 것. 필수 파라미터로 받고, 프리뷰/검수 호출부(SwiftUI `#Preview`·View body = MainActor)에서 명시적으로 주입.

- **2026-07-22 · 스프라이트 시트에서 자른 프레임을 원본 좌표 그대로 쓰면 캐릭터가 튄다**
  - 증상: 닭 idle/action 두 장이 같은 941×1672 캔버스인데 캐릭터 x좌표가 최대 138px 어긋남(annoyed stage1 등). 공통 crop box를 쓰면 전환 때 캐릭터가 옆으로 점프.
  - 원인: 2×3 생성 시트를 6칸으로 분할할 때 칸마다 캐릭터 위치가 달랐음(아트 의도가 아니라 분할 아티팩트). 이웃 칸에서 잘려 들어온 조각(헬창닭 2단계 발밑 빨간 점, 3단계 우측 회색 조각)도 있어 bbox까지 오염.
  - 교훈: 프레임 정렬 기준은 **원본 캔버스 좌표가 아니라 알파 bbox**. 프레임별로 타이트 크롭 → 캐릭터 단위 공통 캔버스에 **bottom-center 배치**해야 idle/action·단계 전환 모두 안 튄다. 배경 제거는 색 임계값 말고 **테두리에서 시작하는 연결 성분**으로(흰 깃털 보존). 테두리에 닿거나 본체 발밑보다 아래에 있는 조각은 버릴 것. `CreatureArtTests`가 캔버스 크기·종횡비 동일성을 회귀 검증한다.

- **2026-07-22 · `simctl install`이 무한 행 → CoreSimulator 서비스 재시작으로 해결**
  - 증상: 시뮬레이터는 Booted인데 `xcrun simctl install`이 5분+ 멈춤. 이후 `simctl` 호출까지 전부 블록(`get_app_container`도 행).
  - 원인: CoreSimulatorService 데몬이 꼬임. 앱/코드 문제 아님(같은 커밋으로 `xcodebuild test`는 82개 통과).
  - 교훈: `kill -TERM <hung simctl>` → `xcrun simctl shutdown all` → `killall -9 com.apple.CoreSimulator.CoreSimulatorService` → 재부팅 후 재설치. **DerivedData는 건드리지 말 것**(빌드 산출물은 멀쩡하다). 29MB 앱이라 정상 설치도 1~2분 걸리니 폴링으로 기다릴 것.

- **2026-07-22 · SourceKit이 모듈 전체를 "Cannot find type"으로 오진 → 무시하고 빌드로 확인**
  - 증상: 파일 추가 후 IDE 진단이 `Rarity`/`AppColor`/`Creature` 등 기존 타입까지 전부 "Cannot find in scope"로 표시.
  - 원인: 파일시스템 동기화 그룹에 새 파일이 들어오면서 SourceKit 인덱스가 일시적으로 깨짐. 실제 컴파일은 정상.
  - 교훈: 프로젝트 전반이 한꺼번에 "not found"로 뜨면 코드 문제가 아니라 인덱스 문제다. 고치려 들지 말고 `xcodebuild build`로 판정할 것.

- **2026-06-12 · UITest "Simulator device failed to launch" → 코드 크래시로 오인 금지**
  - 증상: `xcodebuild test`가 앱 런치 실패를 반복 재시도하며 묶임. 동시에 `MobileCal`/`WidgetRenderer` .ips 크래시 리포트 발생.
  - 원인: 시뮬레이터 launchd 불안정(테스트 호스트 런치). MobileCal/WidgetRenderer는 **시스템 앱**이라 우리 앱과 무관. 우리 앱(Eggtimer/hatchly) .ips는 없음 = 코드 크래시 아님.
  - 교훈: 런치 실패 시 우리 번들 .ips 유무로 코드 크래시/환경 문제 구분. 검증은 `simctl install + launch`로 직접 런치(살아있으면 정상) + `-only-testing:EggtimerTests`로 UITest 제외하고 순수 로직만 확인.

- **2026-07-28 · 파이프친 백그라운드 xcodebuild "완료" 알림을 믿고 두 번째 빌드 띄움 → build.db 락 충돌**
  - 증상: 백그라운드 `xcodebuild test ... | tail -30`이 "completed exit 0"으로 알림 왔길래 두 번째 test를 띄움 → `error: unable to attach DB: database is locked. Possibly there are two concurrent builds` → TEST FAILED(EXIT 65). 코드 실패 아님.
  - 원인: `| tail`은 xcodebuild가 **stdout을 닫으면**(테스트 출력 끝) 종료 → 백그라운드 태스크가 "완료"로 알림. 하지만 xcodebuild **프로세스는 xcresult 마무리 중**이라 아직 살아서 build.db 락을 쥐고 있음. tail 파이프의 exit도 xcodebuild의 실제 exit를 마스킹(항상 0).
  - 교훈: 백그라운드 xcodebuild는 (1) `| tail` 대신 `> log 2>&1; echo EXIT=$?`로 **실제 exit 캡처**, (2) 다음 build/test 띄우기 전에 `pgrep -f xcodebuild`로 **프로세스 실제 종료 확인**(태스크 "완료" 알림 ≠ 프로세스 종료), (3) 빌드는 **직렬화**(동시 실행 금지, 같은 DerivedData 공유). kill 금지(로그의 결과번들 손상 교훈).

- **2026-08-09 · `xcodebuild build` 성공을 "테스트 코드도 컴파일된다"로 오해**
  - 증상: 킬스위치 작업 후 `xcodebuild build`가 BUILD SUCCEEDED / error 0으로 통과해 "빌드 통과"라고 보고했는데, 바로 뒤 `xcodebuild test`가 EXIT 65로 실패. 원인은 새 테스트 파일의 `import Foundation` 누락(`JSONEncoder`·`Data` not in scope).
  - 원인: `xcodebuild build`는 **앱 타깃만** 컴파일한다. 테스트 타깃은 `test` 액션에서야 컴파일된다. 그래서 build 통과가 테스트 코드의 컴파일을 전혀 보장하지 않는다.
  - 교훈: 테스트 파일을 새로 쓰면 **build 결과로 "통과"라고 말하지 말 것**. `xcodebuild test`까지 끝나야 판정이다. 그리고 EXIT 65는 "테스트 실패"가 아니라 **테스트가 아예 안 돈 것**일 수 있다 — `xcresulttool`이 `result=unknown / passed=0 / failed=0`을 주면 컴파일 단계에서 죽은 것이니 로그의 `error:` 라인부터 볼 것.

- **2026-08-13 · 투명 영상(HEVC 알파)에서 `premultiply` 필터 누락 → 앱 배경 위에 회색 판**
  - 증상: 부화 버스트를 mp4→HEVC+알파로 교체했더니 영상 사각형이 회색(59,53,60)으로 보임. 알파 자체는 정상(AVFoundation이 `ContainsAlphaChannel=1`, 파일을 빨강 배경 위에 올리면 파편이 깔끔히 합성됨).
  - 원인: ffmpeg `colorkey`는 **알파만 0으로 만들고 RGB는 원본 배경색(#25232A)을 남긴다.** VideoToolbox가 결과를 `PremultipliedAlpha`로 태깅 → CoreAnimation이 `src + (1-a)*dst`로 합성 → 투명 영역마다 그 색이 **더해짐**. 산수로 확정: 앱 배경 (23,19,16) + (37,35,42) = 측정값 (59,53,60), 초록 위 (0,255,0)+(37,35,42)=(37,255,44) ✓.
  - 교훈: 컬러키로 알파를 만들면 반드시 `premultiply=inplace=1`을 붙인다. 그리고 **"레이어 배경색이 이상하다"고 추측하지 말고 배경색을 빨강/초록으로 바꿔 픽셀값을 재라** — `out = src + (1-a)*dst`가 성립하면 premultiply 문제다(배경색 자체가 원인이면 배경만 바뀌고 더해지진 않는다). ffprobe는 알파 유무를 못 보여준다(보조 레이어) → AVFoundation/유닛테스트로 판정.

- **2026-08-13 · 투명 영상 캔버스를 원본 그대로 쓰면 캐릭터가 작아진다**
  - 증상: 942×1672 영상을 `.scaledToFit().frame(height: 240)`에 넣으면 알이 기존 PNG(590×566 캔버스)의 1/3 크기.
  - 원인: `scaledToFit`은 **캔버스 기준**으로 맞춘다. 기존 PNG는 941×1672 원본을 `x=175,y=672,590×566`으로 이미 크롭해 쓰고 있었다.
  - 교훈: 같은 자리에 들어가는 새 에셋은 **캔버스 크롭을 기존 에셋과 맞춘다**(특히 `.frame(height:)` 기준인 세로). 크롭 전에 전 프레임 알파 bbox를 재서 잘리는 게 없는지 확인할 것(여기선 왼쪽 5px이 잘려 좌우 8px씩 확장했다).

- **2026-08-13 · `.plusLighter` 합성에서 불투명도를 일반 알파처럼 잡아 화면이 백색으로 탐**
  - 증상: 부화 리빌 전체화면 섬광을 `peakOpacity = 0.92` + `.blendMode(.plusLighter)`로 넣었더니 **1.4초간 화면 전체가 완전 백색**. 픽셀아트가 통째로 사라짐.
  - 원인: `.plusLighter`는 덮는 게 아니라 **더한다**(`dst + src`). 어두운 배경(23,19,16) 위에서 0.92×흰색을 더하면 즉시 255로 포화된다. 게다가 방사 그라디언트의 흰 코어를 반경의 22%까지 깔아둬서 포화 영역이 화면 대부분이었다.
  - 교훈: 덧셈 합성에선 불투명도 체감이 곱절이다. **0.7 언저리에서 시작**하고, 흰 코어는 반경의 10% 이내로 좁힌 뒤 바깥은 채도 있는 색(앰버)으로 길게 끌어 "가운데만 타고 바깥은 발광"을 만든다. 그리고 **코드에서 눈대중하지 말고 시뮬 스크린샷의 평균 휘도로 확인**할 것.
  - 덤: 전체화면 섬광은 광과민성 유발 요인이라 `accessibilityReduceMotion`에서 세기를 낮춰야 한다(연출을 지우지 말고 자극만 낮춘다). 화면 흔들림도 같이 끈다.

- **2026-08-13 · 전체화면 이펙트를 화면 중앙에서 터뜨려 알과 어긋남**
  - 증상: 섬광이 화면 정중앙에서 퍼지는데 알은 화면 위쪽에 있어, 빛과 폭발 그림의 중심이 따로 놀았다.
  - 원인: `.overlay`의 좌표계는 화면 전체라 기본 중심이 화면 중앙이다. 알은 VStack 안 임의 위치.
  - 교훈: 발광 지점은 `PreferenceKey`로 대상 뷰의 `frame(in: .global)` 중심을 올려 받는다. 그리고 발광 지점이 중앙에서 벗어나면 화면을 덮는 반경도 커져야 한다 — **대각선 절반이 아니라 "가장 먼 모서리까지의 거리"**로 잡을 것.

- **2026-09-30 · 테스트의 배열 리터럴 안 산술식 → "unable to type-check in reasonable time"**
  - 증상: `for width: CGFloat in [375 - 48, 393 - 48, ...]`에서 테스트 타깃 컴파일 실패(EXIT 65, xcresult `result=unknown / 0 tests`). 앱 build는 통과.
  - 원인: 리터럴 산술 여러 개 + CGFloat 추론 조합이 타입체커 조합 폭발을 일으킴.
  - 교훈: 테스트 입력값은 **계산된 상수로 적고 주석에 유도식**을 남긴다(`let widths: [CGFloat] = [327, 345]  // 375-48, 393-48`).

- **2026-10-23 · `git switch main` 실패를 못 보고 다른 브랜치 테스트 결과를 main 것으로 읽을 뻔함**
  - 증상: `git switch -q main && ...; xcodebuild test`로 main을 검증했는데 260개 통과 — 실제로는 feat 브랜치 결과였다. main은 270개.
  - 원인: main이 다른 세션의 worktree(`timer_app-reactions`)에 체크아웃돼 있어 `fatal: 'main' is already used by worktree`로 switch 실패. 그 뒤를 `;`로 이어서 테스트가 그냥 돌았다.
  - 교훈: 특정 브랜치를 검증할 땐 **결과 보고 전에 HEAD 커밋을 확인**하고, 실패하면 멈추도록 `&&`로만 잇는다. 다른 worktree가 잡고 있는 브랜치는 `git worktree add --detach <임시경로> <브랜치>`로 따로 꺼내 검증하고 끝나면 `git worktree remove`.

- **2026-10-23 · Xcode 열린 채로 터미널에서 브랜치 전환 → Xcode 빌드만 "cannot find 'PokeCounter'"**
  - 증상: 터미널에서 `git switch main` 후 Xcode Run이 반복 실패. 같은 폴더 `xcodebuild build`는 성공.
  - 원인: 새 브랜치에서 생긴 파일(`PokeCounter.swift`)을 이미 열린 Xcode 창이 파일 목록에 반영하지 못함(동기화 그룹 캐시). 코드 문제 아님.
  - 교훈: Xcode가 열려 있을 때 터미널로 브랜치를 바꾸면 사용자에게 **프로젝트 닫고 다시 열기**(안 되면 Shift+Cmd+K 클린)를 같이 안내한다. 판정은 `xcodebuild build`로.

- **2026-10-23 · 문서에 적힌 "ASC 최신 빌드 = 5"를 믿고 build 6으로 업로드 → 거부**
  - 증상: `exportArchive`가 "The bundle version must be higher than the previously uploaded version: '7'"로 실패(서명·검증은 통과).
  - 원인: 문서 작성 후에도 사용자가 Xcode에서 업로드를 더 했다(Xcode가 업로드 때 번호를 자동 증가). 업로드 번호는 심사 제출 여부와 무관하게 **올린 적 있는 모든 빌드**보다 커야 한다.
  - 교훈: 빌드 번호는 문서로 단정하지 말 것. 거부 메시지가 최신 번호를 알려주니 그 +1로 다시 아카이브한다(번호가 Info.plist에 서명돼 들어가므로 재아카이브 필수).

- **2026-10-12 · 코드의 `defaultValue`만 보고 UI 문구를 단정 → 틀린 정정**
  - 증상: `String(localized: "mode.normal", defaultValue: "Timer")`를 보고 "영어 UI는 Timer"라고 체크리스트를 고쳤는데, 실제 영어 화면(기존 스크린샷)은 `Normal`.
  - 원인: 키 기반 문자열은 **`Localizable.xcstrings`의 en 값("Normal")이 defaultValue를 덮는다.** defaultValue는 번역이 없을 때만 쓰인다.
  - 교훈: 유저에게 보이는 문구를 단정할 땐 코드가 아니라 **문자열 카탈로그(또는 실제 화면)**에서 확인한다.

- **2026-10-29 · 휘도로 배경을 지우면 검은 외곽선도 지워진다 → 파스텔 테마에서 휴식 캐릭터가 배경에 녹음**
  - 증상: 포모도로 휴식 장면(`Break*`)이 Butter/Mint/Lavender 배경에서 선이 없고 흐릿함. 커피 속·손잡이 안쪽도 이상. 다크 테마에선 멀쩡해 보여서 늦게 발견.
  - 원인: `make_break_assets.py`가 "어두우면 배경"으로 지워서 bg와 같이 어두운 **외곽선까지 투명**이 됨. 다크 배경이 그동안 지워진 선을 대신 그려주고 있었다. 추가로 2프레임 크로스페이드가 그냥 겹쳐서 중간에 알파가 75%로 떨어져 밝은 배경이 비침.
  - 교훈: 투명 에셋은 **밝은 배경과 어두운 배경 둘 다 위에 합성해서** 확인한다. 배경을 지운 뒤엔 피사체를 몇 px 팽창해 원본 외곽선을 되살리고(스크립트가 가장자리 휘도로 자가검사), 크로스페이드는 `.compositingGroup()` + 위 레이어 `.plusLighter`로 알파 합을 1로 유지한다.

- **2026-10-29 · 포모도로 휴식 카운트다운이 첫 값(4)에 멈춤 — 등급업 기능 탓으로 오인**
  - 증상: 5초 휴식에서 타이머가 4에 멈춰 있다가 5초 뒤엔 정상으로 다음 단계. 사용자는 방금 넣은 Force rarity upgrade 탓으로 의심했지만, 그 기능을 빼도 그대로.
  - 원인: `breakRemainingSeconds`가 시계만 읽는 계산 프로퍼티였다. 휴식 중 `recompute()`는 관찰되는 값을 하나도 안 바꿔 SwiftUI가 다시 안 그림. 휴식 종료 판정은 `recompute` 안에 있어서 정상. 첫 렌더는 내림이라 5가 아니라 4.
  - 교훈: `@Observable`에서 **시간에 따라 변하는 표시값은 틱마다 저장 프로퍼티에 써야** 화면이 따라온다(계산 프로퍼티 안의 `clock()`은 관찰 대상이 아님). 회귀 테스트는 값이 아니라 `withObservationTracking`으로 "변경 알림"을 검사한다. 카운트다운은 올림.

- **2026-10-29 · 사용자 Xcode가 빌드 중일 때 `xcodebuild test` → build.db 락(EXIT 65, 0 tests)**
  - 교훈: Xcode가 열려 있으면 테스트는 `-derivedDataPath <scratchpad>/dd`로 분리해서 돌린다. 시뮬은 테스트 전 부팅 목록을 기록해 **테스트가 새로 켠 것만** 끈다(`shutdown all` 금지 — 사용자가 쓰던 시뮬까지 꺼진다).

- **2026-10-29 · 연출 요청을 내 해석("드르르 떨림")으로 만들어 통째로 롤백**
  - 증상: 등급업 연출로 "부화 영상 전 1.5초 알 좌우 떨림"을 만들었는데 사용자가 원한 건 **기존 알 깨지는 연출에 "딸각딸각" 금이 한두 번 더 가다 딱 터지는 것**. 기능째 롤백(브랜치 `feat/rarity-upgrade`에 보존). 같이 보고된 "4초 멈춤"은 이 기능과 무관한 기존 휴식 카운트다운 버그였다(바로 위 항목).
  - 원인: 음성 입력 "R R R 모션"을 "드르르"로 추측하고, 추측한 선택지만 내밀어 사용자가 그중 하나를 골랐다. 선택지 안에 진짜 의도가 없었다.
  - 교훈: 연출 요청은 **기존 에셋·연출 단계(금 가는 6단계, 버스트 영상)를 이름으로 짚어** 어느 지점에 무엇을 더하는지 확인받는다. 부화 타이밍을 늘리면 포모도로 다음 블록 진행(`advanceAfterReward`)이 같이 밀리므로 그 흐름까지 실제로 돌려볼 것.

- **2026-10-23 · `HomeView.body` 수식어 사슬에 `.onChange` 하나 추가 → "unable to type-check in reasonable time"**
  - 증상: 동료 반응 점프용 `.onChange(of: dialogue.currentLine?.id)`를 body 끝 `.onChange` 묶음에 붙였더니 `HomeView.swift:364`에서 타입 체크 시간 초과(TEST BUILD FAILED).
  - 원인: `HomeView.body`는 `.onChange`·`.sensoryFeedback`·`.sheet`·`.overlay`가 이미 한계까지 이어진 단일 식이다. 하나만 더해도 타입체커가 포기한다.
  - 교훈: `HomeView.body` 사슬에 수식어를 더하지 말 것. 그 상태를 실제로 그리는 **하위 뷰(예: `dialogueBubble`)에 붙이거나** 별도 `ViewModifier`/computed view로 쪼갠다.

- **2026-11-06 · Product Page Header를 "브랜드 아트"로 만들라고 안내 → 2.3.3 반려**
  - 증상: 1.0 (9)가 Guideline 2.3.3으로 반려. "Product Page Header screenshots do not show the actual app in use."
  - 원인: 크리에이티브 체크리스트가 Header를 "세계관 중심, 앱 UI는 보조로만"으로 설계했다. Apple 가이드 문구("express your brand")는 허용처럼 읽히지만 **심사관은 헤더도 스크린샷처럼 실제 앱 화면을 요구**했다.
  - 교훈: 스토어 노출 이미지(헤더·검색결과 포함)는 **실제 앱 화면이 주인공**이어야 한다. 마케팅 아트는 보조 장식까지만. 문서 문구보다 심사 실례를 따른다.

- **2026-11-07 · 테스트 앱 설치 멈춤을 16분 동안 못 알아챔 → 사용자 "왜 이렇게 오래 걸려?"**
  - 증상: `xcodebuild test`가 빌드 후 로그가 멈춘 채 진행 없음. 클론 시뮬(1회차)·본 시뮬(2회차, CoreSimulator 재시작 후) 둘 다 `Installing app`에서 정지. 컴파일은 통과.
  - 원인: 시뮬레이터 설치 단계 행(2026-07-22와 같은 증상). 디스크 97% 사용(14GB 남음)도 의심. 코드 문제 아님.
  - 교훈: 빌드가 끝났는데 테스트 출력이 없으면 **결과번들 `Staging/**/Session-*.log` 마지막 줄**을 본다. `Installing app`에서 3분 넘게 멈춰 있으면 행으로 판정하고 바로 멈춘 뒤 보고(재시도 최대 2번). 툴 타임아웃보다 긴 sleep 폴링 루프 금지.

- **2026-11-07 · codex 패널에 `/new`를 원격으로 보냈더니 worktree 세션이 열려 작업이 안 돌았음**
  - 증상: 예약 스크립트가 herdr로 `/new` + 지시문을 보냈는데, codex 하단 경로가 `~/.codex/worktrees/a2a1/timer_app`로 바뀌고 지시문은 실행 안 됨. 그 worktree엔 untracked 작업지시서(`BRIEF2.md`)가 없어 그대로 돌았으면 엉뚱한 곳에 저장될 뻔.
  - 원인: codex의 새 세션 흐름이 worktree를 고르는 화면을 거쳤고, 원격 Enter가 그 선택을 눌러버림. 긴 지시문은 붙여넣기 모드라 Enter 한 번으로 제출 안 될 때도 있었다.
  - 교훈: codex 재시작은 `/quit` 후 셸에서 `codex --yolo -C <repo> "<지시문>"`으로 **인자로 넘긴다**. 보낸 뒤 하단 경로가 레포인지·`Working`이 떴는지 `herdr pane read`로 확인. 이미지 많이 보는 긴 세션은 컨텍스트가 커져 `Bad Request`로 죽으니 캐릭터 단위로 끊고 새 세션으로 잇는다.

- **2026-11-07 · "시뮬 직접 띄우지 말 것" 메모리 규칙을 놓치고 평가용 스크린샷 찍으려 부팅 → 2분+ 행**
  - 증상: 앱 평가 중 `DEMO_SEED` 화면을 찍으려 `simctl boot`를 했는데 `bootstatus`가 2분 넘게 멈춤. 사용자 "렉 심하니 잘 안 켜지면 켜지 마".
  - 원인: 작업 방식 메모리에 "시각 확인은 사용자 몫, 시뮬 띄우지 말 것"이 이미 있었는데 평가 작업은 예외라고 여기고 확인 안 함.
  - 교훈: 시각 평가는 레포의 실기기 캡처(`images/inapp/`)와 원본 에셋 PIL 합성으로 한다. 최신 화면이 꼭 필요하면 시뮬을 켜지 말고 사용자에게 캡처를 요청한다.

- **2026-11-07 · 아이패드 배경을 아이폰 팔레트에 "가장 가까운 색"으로 다시 칠함 → 벽이 갈색·하늘이 얼룩**
  - 증상: 따로 생성된 가로 그림(벽 #551A2F)을 아이폰 결과 24색에 최근접 매핑했더니 벽 전체가 벽난로 그늘색(#4A2929)으로, 남색 하늘은 두 색이 섞인 얼룩으로 바뀜.
  - 원인: 큰 면의 색이 팔레트의 "같은 역할" 색보다 다른 물체의 색에 더 가까울 수 있다(RGB 거리 19.5 vs 22). 최근접 매핑은 역할을 모른다.
  - 교훈: 두 그림의 색을 맞출 땐 **역할이 같은 넓은 면(위 벽·하늘 / 바닥)을 기준점으로 채널별 1차식 보정 후** 각자 양자화한다(`make_christmas_backgrounds.py`의 `match_colors`). 결과는 반드시 눈으로 본다.

- **2026-11-12 · 배경 시안을 원본 전체 그림으로만 보여줘 사용자가 "기기에서 잘리는 버전"을 골랐음**
  - 증상: 눈 덮인 밤 v2(산타 썰매가 달 오른쪽)와 v3(썰매를 안쪽으로 옮김)를 원본 그대로 비교시켰더니 v2 확정. 실제 아이폰에선 오른쪽이 잘려 산타가 안 보임 → 다시 작업.
  - 원인: 요즘 아이폰은 2:3 그림의 가운데 약 69%(1024 기준 x≈160–860)만 보인다. 잘린다고 말로만 알렸고, 고르는 그림 자체는 잘리지 않은 원본이었다.
  - 교훈: 배경 시안은 **기기에서 실제로 보이는 크기로 잘라서**(아이폰·아이패드 각각) 나란히 보여주고 고르게 한다. 중요한 소품은 처음 지시문부터 안전 영역(x 160–860) 안에 두라고 적는다.

- **2026-11-25 · 생성 그림을 축소 시트로만 보고 "좋다"고 보고 → 엘프 펭귄 부리 옆 입꼬리를 사용자가 발견**
  - 증상: codex가 그린 엘프 펭귄에 부리와 따로 노는 웃음 선(입꼬리)이 있었는데, 260px 시트만 보고 "엘프 좋음"이라고 보고. 빨간코 펭귄도 빨간 공이 부리를 가리고 그 아래 입 선이 있었다.
  - 원인: 얼굴 같은 작은 부분의 잘못은 축소본에서 안 보인다. 펭귄은 부리가 입인데 생성 모델이 사람 얼굴처럼 입 선을 따로 그린다.
  - 교훈: 생성 캐릭터를 보고하기 전에 **얼굴을 원본 해상도로 잘라 확대해서** 본다(눈·입·부리). 지시문에 "부리가 유일한 입, 입 선 금지" 같은 종(種) 규칙을 적는다. 큰 작업 전엔 캐릭터마다 **초안 한 장으로 디자인 승인**부터 받는다(codex 사용량 절약).

- **2026-11-27 · "막힌 안쪽 배경" 규칙이 흰 털을 배경으로 먹음 → 북극곰 2단계가 idle↔action마다 하체가 까맣게 깜빡임**
  - 증상: 북극곰 2단계 action만 배·다리 털 29,719px가 투명 → 앱 다크 배경이 비쳐 몸이 검게 보임. 눈올빼미 3단계 idle 배 깃털도 16,360px 같은 증상. 원본 그림은 멀쩡.
  - 원인: `make_christmas_assets.py`의 고리 안쪽 배경용 규칙(배경색과 ≤8인 덩어리가 `ENCLOSED_MIN`px 이상이면 거기서 다시 지움)이 200px 기준이었다. 그늘진 흰 털이 배경 베이지와 거의 같은 덩어리(최대 441px)를 만들어 씨앗이 됐고, 털 전체로 번졌다. "흰 털은 배경과 거리 30+"라는 주석 가정이 틀렸다. 다크 배경 시트에선 지워진 털이 그냥 그늘처럼 보여 놓쳤다.
  - 교훈: 배경 제거 규칙을 바꾸거나 새 캐릭터를 넣으면 **모든 프레임을 빨강 배경 위에 합성해서** 본다(구멍이 빨갛게 드러난다). 씨앗 기준은 실측으로 가른다(털 ≤441px, 진짜 막힌 배경 ≥1,204px → 1000). 이제 스크립트가 이 규칙으로 지운 프레임마다 `enclosed bg: … -Npx`를 찍으니, 고리 없는 캐릭터에서 이 줄이 뜨면 의심할 것.

- **2026-11-28 · 부화 영상 `colorkey`가 알 외곽선까지 지움 → 파스텔 테마에서 선이 점선처럼 끊김**
  - 증상: Butter·Mint·Lavender에서 `HatchBurst.mov` 알 테두리 검은 선에 구멍. 다크 테마에선 멀쩡.
  - 원인: `colorkey=0x25232A:0.10`이 배경과의 거리만 봐서, 검은 선과 배경 사이 H.264 번짐(거리 0.03~0.10)도 배경으로 지웠다. 어두운 앱 배경이 지워진 자리를 대신 칠해줘서 안 보였다(2026-10-29 휴식 장면과 같은 병).
  - 교훈: 영상 알파도 PNG와 같이 **테두리 flood fill + 방향별 허용치**(배경보다 어두운 쪽 ≤0.025 = 선 보존, 밝은 쪽 ≤0.10 = 빛 번짐 제거)로 만든다(`scripts/make_hatch_burst_video.py`). 투명 에셋을 바꾸면 **파스텔 3색 + 빨강 위에 합성**해서 3배 확대로 본다 — 다크 배경 확인만으로는 외곽선 구멍을 못 잡는다.

- **2026-11-28 · 첫 비소모성 IAP를 "버전 페이지의 앱 내 구입 칸"에서 붙이라고 안내 → 칸이 없어 1.1만 두 번 따로 제출됨**
  - 증상: "첫 번째 비소모성 앱 내 구입은 새로운 앱 버전으로 제출해야 합니다" 경고가 반복. 1.1이 IAP 없이 두 번 "심사 대기 중"이 됐다가 개발자 거절로 되돌림.
  - 원인: 지금 App Store Connect는 **"제출 초안" 하나에 버전과 IAP를 함께 담는 방식**이다. 버전 페이지의 "앱 내 구입 및 구독" 칸은 조건부로만 보인다. 버전 페이지 "심사에 추가" 버튼 옆의 **작은 드롭다운**으로 "기존 초안에 추가"를 골라야 IAP 초안과 합쳐진다. 그냥 누르면 새 제출물이 따로 생긴다.
  - 교훈: IAP 제출 안내는 "앱 심사 → 초안 줄이 `iOS 1.x · 2개의 항목`이 되기 전엔 어떤 창에서도 제출 금지"로. 그리고 What's New·스토어 문구엔 🎄·•·— 같은 기호를 넣지 말 것("유효하지 않은 문자" 오류, ASCII만으로 통과). 화면 흐름을 추측으로 안내하지 말고 사용자에게 캡처를 먼저 받는다.

- **2026-12-01 · 픽셀 글꼴(Galmuri11)을 이미지에 그렸더니 "저화질" — 안티에일리어싱 + 격자 크기 착각**
  - 증상: 이벤트 이미지의 "Merry Christmas"가 뿌옇고 뭉개져 보임(사용자 "너무 저화질").
  - 원인: PIL이 11px로 글자를 그리며 가장자리를 회색으로 부드럽게 칠했고, 그걸 8배로 키우자 회색 칸까지 같이 커졌다. 안티에일리어싱을 끄자 이번엔 글자가 찌그러졌다 — Galmuri11의 실제 픽셀 격자는 이름과 달리 **12px**다.
  - 교훈: 픽셀 글꼴을 이미지로 만들 땐 `ImageDraw.fontmode = '1'` + **글꼴 고유 격자 크기(Galmuri11 = 12px)**로 그린 뒤 정수배 NEAREST 확대. 결과는 축소본 말고 **1:1 크롭**으로 확인한다(`scripts/make_event_media.py`).

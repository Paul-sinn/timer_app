# 1.1.1 (13) 코드리뷰 수정 — 2026-12-01, 사용자 "A로 다 고치자"

- [x] 1. 집중 음악: 우리가 멈춘 뒤 다시 켜면 처음부터가 아니라 이어서(`FocusMusic.start` node.stop 조건)
- [x] 2. 집중 음악: 제어센터·알림 배너(.inactive)에 꺼지지 않게 — 백그라운드에서만 끔
- [x] 3. 집중 음악: 전화·Siri로 끊기면 isPlaying=false(효과음이 무음 스위치 무시하던 것)
- [x] 4. "Reveal" 대기 중 월드 전환 막기(받을 캐릭터 유실)
- [x] 5. 별점 요청: 집중 중 Stop(포기) 직후엔 묻지 않기
- [x] 6. 앱이 꺼진 사이 끝난 세션: 기록 유실(onSessionEnd nil) + 동료 있으면 Reveal에서 멈춤 → 세션에 동료 id 저장 + 결과 버퍼 + Reveal이 진화도 처리
- [x] 7. 규칙 위반: 미리 듣기·구매 시트 배경 예외만 CLAUDE.md에 명시. 하드코딩 간격·글꼴은 1.0 코드 포함 96곳 기존 패턴이라 핫픽스에서 제외 → 별도 정리 작업(화면 확인 필요)
- [ ] 8. 테스트 전부 → 빌드 13 → 업로드

# 앱 잠금(Screen Time) 집중 세션 (1.2) — 2026-11-30 계획, 사용자 확인 대기

> 브랜치: `feat/app-blocking` (애플 Family Controls 배포 승인 전엔 업로드 불가 → 승인까지 분리).
> 확정(사용자 2026-11-30): ① 잠금+완료 세션 = 뽑기 +1(최대 4 유지) ② 잠금 세션만 백그라운드·화면 꺼짐에도 타이머 계속 ③ 포모도로 휴식엔 잠금 해제.
> 미결: 수동 일시정지 때 잠금(추천: 풀고 보너스 유지) · 시계 조작 방지(추천: 넣기) · 스위치 위치(추천: 설정 화면 1개).

## 설계 요점
- 세션 플래그 `ActiveSession.blocking: Bool?` — 진행 중 세션 JSON(UserDefaults)에만. `@Model`·Supabase 변경 없음(보너스는 부화 순간에만 읽음).
- 잠금 규칙 하나: **집중 시간이 세어지는 동안만 잠금**(running && !휴식). 일시정지·휴식 = 해제, 재개·다음 블록 = 다시 잠금.
- 안전장치: 잠글 때마다 DeviceActivity 일정(세션 끝 시각) 등록 → 모니터 확장이 끝나면 잠금 전부 해제(앱이 죽어도).
- v1 제외: 잠금 화면 꾸미기 확장, App Group, 잠금 세션 통계.

## 할 일
- [ ] 1. `FocusReward.draws(focusSeconds:blocked:)` — 테스트 먼저(25→2, 50→3, 75→4, 100→4)
- [ ] 2. `Services/AppBlocker.swift` 프로토콜 + `ScreenTimeBlocker`(가짜로 테스트 가능하게)
- [ ] 3. `SessionManager`: 시작 시 blocking 판정, 잠금 동기화(persist/clearSession/restore), 잠금 세션은 백그라운드 자동정지 생략, 권한 회수 시 보너스 취소+정지 규칙 복귀, 포모도로 블록이 백그라운드에서 끝나면 실제 끝 시각부터 휴식 — 테스트 12개 먼저
- [ ] 4. **기존 버그 수정**: 콜드런치 `restore()`가 init 안에서 세션을 끝내면 `onSessionEnd`가 아직 nil이라 기록 유실 + 동료 있으면 "Reveal"에서 멈춤 → 결과 버퍼링 + `.onAppear`에서 완료 처리(HomeView body 사슬에 수식어 추가 금지)
- [ ] 5. HomeView: 부화 draws에 blocked 반영, 잠금 세션 끝 알림(일시정지 넛지 대신)
- [ ] 6. 설정 화면 `AppBlockingRows`(스위치 + 앱 고르기 + 권한 요청) + 4개 언어 번역 — 번역 테스트 먼저
- [ ] 7. 모니터 확장 `intervalDidEnd` → `clearAllSettings()` (사용자가 Xcode에서 타깃 추가 후)
- [ ] 8. 실기기 체크리스트(화면 꺼도 진행·잠긴 앱·강제종료 후 해제·포모도로 휴식·권한 회수·잠금 안 한 세션 그대로)

## 사용자 몫 (Xcode·애플)
- [ ] Eggtimer 타깃 → Signing & Capabilities → + **Family Controls**
- [ ] File → New → Target → **Device Activity Monitor Extension**, 이름 `ShieldMonitor`, 팀 268R7NFSWJ, 최소 iOS 26.5, 여기에도 + Family Controls
- [ ] 애플 배포 승인 신청(https://developer.apple.com/contact/request/family-controls-distribution) — 번들 ID `com.paulsin.hatchly` + `com.paulsin.hatchly.ShieldMonitor`
- [ ] 실제 아이폰 준비(시뮬레이터에선 동작 안 함)

## 실기기로만 확인 가능한 위험
- DeviceActivity 일정 최소 15분 — 과거 시작 허용 여부 미확인(안 되면 마지막 15분 이내엔 앱 정지 상태에서 해제가 최대 15분 늦을 수 있음)
- 모니터 시작/중지가 `intervalDidEnd`를 비동기로 불러 방금 건 잠금을 풀 가능성

---

# 크리스마스 월드 팩 (1.1) — 2026-11-07 확정판

> 기획 단일 출처: `docs/CREATURES.md` (10종 · 48/30/16/6 · 새 캐릭터 우선 · 천장 3번 · 팩 전략).
> 브랜치: `feat/christmas-world` (main = 1.0 심사 라인이라 분리).
> 역할 분담(2026-11-07 사용자): **이미지 = 사용자가 웹에서 생성** / **로직·연결 = Claude 자율 진행, 마지막에 사용자 리뷰**.

## 결정 (확정)
- 판매: 비소모성(평생 소장), 시즌 끝나도 계속 판매
- 월드 드롭다운: 월드 = 캐릭터 + 배경 + BGM 한 세트. 월드 바꿀 때 알·동료 있으면 경고 후 리셋, 도감·통계 유지
- 10종: 흔함 4(빨간코·산타·엘프·선물상자 펭귄) · 보통 3(눈사람 슬라임·꼬마 불씨·북극여우) · 레어 2(진저브레드 병아리·눈올빼미) · 전설 1(북극곰)
- 추첨: 등급 48/30/16/6(등급 안 균등 → 1마리당 12/10/8/6%) + 새 캐릭터 우선 + 같은 캐릭터 최대 3번(미완성일 때만) → **최대 28번 안에 완성 보장**
- BGM: 집중 중 1곡 반복 + 켜기/끄기, 다른 앱 음악과 섞임
- 동료 다시 데려오기: 보류 / 최종 진화 도감: 미정

## 일정 (12/1 심사 제출 역산)
- 선행조건: 1.0 승인 (build 10 심사 중)
- ~11/13 로직·연결(Claude) + 그림 스타일 확정(사용자)
- ~11/27 그림 60장 · 배경 · BGM(사용자) → 에셋 반영(Claude, 맥 로컬)
- 11/28~30 상품 등록 · Sandbox 구매 테스트 · 스크린샷 → 12/1 제출

## 할 일
### 사용자
- [ ] 1.0 심사 통과
- [ ] App Store Connect: 유료 앱 계약·세금·은행 정보
- [ ] 앱 안 결제 상품 등록(비소모성) — 상품 ID는 코드의 `World.productID`와 같아야 함 → 리뷰 섹션에 적어둠
- [ ] Higgsfield 상업적 사용 약관 + 플랜
- [ ] 그림 60장(10종 × 3단계 × 기본/동작), 원본은 `images/final-character/{이름}/` 규칙대로
- [ ] 크리스마스 배경(아이폰 세로 + 아이패드 와이드), BGM 1곡(.m4a, 가사 없음, 끊김 없는 반복)
- [ ] 실기기 Sandbox 구매·복원 확인

### Claude (로직·연결) — 진행 기록은 아래 체크
- [x] `World`(기본·크리스마스): 캐릭터 목록·등급 확률·천장·새 캐릭터 우선·상품 ID 단일 출처 (TDD)
- [x] `CreatureSpecies` 10종 + 소속 월드, 월드별 추첨. **기본 월드 결과 불변**(같은 시드 = 같은 결과 테스트)
- [x] 성격 10개 + 대사(인사 3 · 집중 중 8 · 연타 4)
- [x] 부화가 선택한 월드·보유 칸 수를 반영
- [x] 팩 소유 확인(StoreKit 2) + 구매·복원, DEBUG 잠금 해제 토글
- [x] 홈 월드 드롭다운(잠김 → 구매 화면), 바꿀 때 경고 후 리셋
- [x] 구매 화면: 10종 미리보기 + 확률표(3.1.1) + "최대 28번 안에 전부 획득 보장"
- [x] 도감 월드별 보기
- [x] 그림 도착 전 임시 표시(이모지 자리표시)
- [x] `DRAW_ODDS.md` 크리스마스 표
- [ ] 그림·배경·BGM 도착 후: 에셋 반영 · `CreatureArtTests` · 배경 테마 · 눈 효과 · BGM 재생
- [x] (11/7 추가) 크리스마스 부화 그릇 = 선물상자: `World.vesselStageAssets`(기본=알 crack 6장 그대로, 크리스마스=`giftbox_stage1~6`)
      + `vesselAsset(stage:exists:)` — 상자 그림이 번들에 없으면 알로 대신. `EggView(world:)`, 홈에서 선택 월드 전달 (TDD)
- [x] (11/7 추가) 설정 화면 "Restore purchases" 행(구매 화면 밖에서도 복원 — 심사 3.1.1)
- [x] (11/7 추가) 눈 내리기 `SnowfallView`(코드 연출, 그림 없음): `World.hasSnowfall`(크리스마스만), 홈 배경 위·UI 아래.
      네모 픽셀 눈 70개 · 초당 20프레임 제한(집중 중 배터리) · 동작 줄이기면 멈춘 눈. 위치는 시각의 순수 함수(`SnowfallTests` 6개)
- [x] (11/7) 크리스마스 배경 2종 연결 — A 이브 방(벽난로) · B 눈 덮인 밤(보름달+산타 썰매), 둘 다 v2 · 다크
      · 가공: `scripts/make_christmas_backgrounds.py`(9:16 → 270×480 · 24색 · 4배 보관본). 원본은 `images/backgrounds/source/`
      · 아이패드 가로판 2장: codex 생성(`images/backgrounds/iPad/source/`) → 같은 스크립트, 아이폰 색에 맞춤
      · 동작: `AppTheme.world` + `World.themes/defaultTheme`. 크리스마스 월드면 전 화면 배경 = 크리스마스(처음엔 이브 방),
        설정 Theme·홈 붓 버튼엔 그 월드 배경만. 기본 월드 선택은 기존 키 그대로 → 돌아가면 원래 배경
      · 눈 덮인 밤 눈밭은 원본보다 어둡게(크림 글자 대비 1.4 → 3.5). `AppThemeTests`가 실제 그림 픽셀로 바닥 대비·상단 색 검사
      · 남은 것: B를 v3(썰매가 달 안쪽)로 바꿀지 사용자 결정 → 바꾸면 README의 2줄만 실행
- [x] (11/7) 크리스마스 캐릭터 60장 + 선물상자 6장 에셋 반영 — `scripts/make_christmas_assets.py`
      (테두리 flood fill + 고리 안쪽처럼 막힌 배경도 제거 · 캐릭터별 공통 캔버스 높이 660 · 상자는 알과 같은 590×566·바닥선 548).
      원본: `images/final-character/{slug}/`(북극곰 = v2 강화판), `images/eggs/giftbox_opening_6_stage/`.
      이모지 자리표시 삭제, `christmasFormsHaveAnimatedArt` 활성화 → **307개 전부 통과**
      남은 다듬기 후보: 엘프 펭귄 눈(질린 닭과 겹침) · 북극곰 3단계 건배 포즈 · 선물상자 2→3단계 몸통 변화
- [ ] 선물상자 열리는 순간(뚜껑 펑 + 리본·눈송이·금빛) 6프레임 → 크리스마스용 부화 버스트.
      **지금은 크리스마스도 알 폭발 영상이 나온다**(상자 → 알 파편, 그림 오기 전 임시)

### 리뷰 (2026-11-07, Claude 자율 진행분 — 커밋 `610db7d`)
- **검증 상태**: 앱·테스트 타깃 **컴파일 통과**(에러 0). ~~유닛 테스트 실행은 못 함~~ →
  **11/7 오후 실행 완료: 302개 중 301 통과 · 실패 0 · 건너뜀 1**(`christmasFormsHaveAnimatedArt`, 그림 대기용 disabled).
  WorldTests·ProAccessTests 포함 + 그릇 테스트 4개 추가분까지. 전용 시뮬(생성→테스트→삭제)로 돌려 다른 세션과 안 겹침
- 새 테스트 `WorldTests`(21개) + `ProAccessTests` 3개 추가. 기존 테스트는 "기본 월드" 범위로 바꾸기만 했고 숫자는 그대로
- 정정: `CREATURES.md` 25분 평균 22.4 → **23.0**(앱과 같은 규칙으로 재계산, `DRAW_ODDS.md`에 표)
- 상품 ID: **`com.paulsin.hatchly.world.christmas`** (App Store Connect에 이 ID로 비소모성 등록)
- 로컬 결제 테스트: Xcode → File > New > StoreKit Configuration File → 위 ID로 Non-Consumable 추가 →
  Scheme > Run > Options > StoreKit Configuration 선택 (스킴 파일은 사용자 미커밋 변경이 있어 손대지 않음)
- 결제 없이 미리보기: 설정 > 배경 화면의 "🛠 Pro unlocked (DEBUG)" 토글 = 모든 팩 해제
- 그림 반영 때 할 일: `CreatureArt.animatedBases`/`assetPrefix`에 10종 추가 → `CreatureArtTests.christmasFormsHaveAnimatedArt`
  의 `.disabled` 제거 → `CreatureSpecies.artPlaceholder`(이모지 자리표시) 삭제
- 남은 것: 크리스마스 배경 테마 · 눈 효과 · BGM 재생(에셋 대기) · 설정 화면 "구매 복원"(지금은 구매 화면 안에만)
  · 한국어 번역(새 문자열은 영어만)

### 확인해서 안전한 것
- 구버전 앱은 모르는 캐릭터를 건너뜀(크래시 없음) — `HatchedCreatureRecord.swift:40`, `SyncModels.swift:113`
- Supabase는 캐릭터 이름 길이(1~64자)만 검사 → 새 종 동기화 OK
- 새 종 rawValue는 DB에 저장되므로 **한 번 정하면 바꾸지 말 것**

---

# 1.1 완성도 다듬기 (감사평 후보) — 2026-11-07

> 근거: 앱 감사평 https://claude.ai/artifact/LbzDR3xygKNKkBn1atsyHd 의 "해야 할 일".
> 브랜치 `feat/1.1-polish` (main에서 분기, worktree `../timer_app-polish`). 1.0 build 10 심사 중이라 main·푸시는 사용자 확인 후.

## 한 것
- [x] 효과음 4종 + 집중 음악 1곡 (Higgsfield 무료 크레딧 5 중 4.38 사용) — 원본 `audio/source/`, 다듬기 `scripts/make_sounds.py`, 앱 `Resources/Sounds/`
  - 알 금 1~3단계 작은 "딱" / 4~5단계 "딱-찌직" / 부화 임팩트 "팡" / 레어·전설 등장과 진화 때 반짝임
  - 집중 음악: 집중 중에만, 설정에서 켜야 재생(기본 끔), 다른 앱 음악과 섞임, 박자 맞춘 25.6초 루프
  - 설정에 `Sound effects`(기본 켬, 무음 스위치 따름) · `Focus music`(기본 끔) 추가
- [x] 픽셀 글꼴(갈무리11 Bold, OFL): 타이머 숫자 + 탭 큰 제목 + 화면 제목. 아이폰에서 글꼴 픽셀이 화면 픽셀에 딱 맞는 크기(64·28·24pt)
- [x] 부화 섬광 색 = 등급 (흔함·보통 기존 앰버 / 레어 파랑 / 전설 보라)
- [x] 버튼 모서리 2칸 계단(Primary·Secondary·Danger). Apple 로그인 버튼은 그대로
- [x] 이름 정리: 탭 `MyPage` → `Profile`. 스토어 문구 monster→friend 교체안은 `appstore/app-store-listing-en.md` 맨 위(1.0 문구는 기록으로 유지)
- [x] `docs/APP_REVIEW_NOTES.md`에 1.1 제출 때 바꿀 점 메모

## 해 보고 안 한 것
- [ ] 캐릭터 픽셀 격자 통일: 기계적으로 6·8·11px 격자로 다시 찍어 봤다. 외곽선 진한 닭은 6px에서 괜찮지만
      불사조·백호 같은 전설 캐릭터는 깃털·불꽃이 뭉개져 오히려 나빠진다. **적용 안 함.**
      알은 약 13px 격자, 캐릭터는 격자 없음(측정). 제대로 하려면 처음부터 저해상도 픽셀로 다시 그려야 한다
      → 크리스마스 그림 주문 때 "64×64 같은 실제 픽셀 격자"로 지정하는 게 가장 싸다.
- [ ] 크리스마스 종류 재검토: 메인 세션이 관리하는 초안이라 손대지 않음
- [ ] 배경을 "사는 곳"으로: 1.2 이후 큰 작업이라 이번 범위 밖
- [ ] 카드 테두리 픽셀화: 버튼을 먼저 실기기로 보고 결정
- [ ] 한국어 복원: 1.1 계획에 따로 있음(`Localizable.ko-orphans-backup.json`은 원래 폴더에만 있음)

## 사용자 확인 필요
- [ ] **Higgsfield 무료 플랜 결과물의 상업적 사용 가능 여부** (`audio/README.md`)
- [ ] 실기기에서 소리 듣기 · 픽셀 글꼴/버튼/섬광 색 보기 (나는 시뮬을 띄우지 않았다)
- [ ] 커밋된 브랜치를 main에 합칠지(1.0 승인 후)

---

# 1.1 ~ 1.3 로드맵 (그릴링 확정) — 2026-10-22

## 배경
벤치마킹 리포트(PM 벤치마킹 `docs/BENCHMARK_REPORT.md` + 디자인 리뷰·수익 전략) 기반 그릴링 세션에서 확정.
핵심 진단: Hatcho 보상은 "끝이 있는 수집(12/12)" → 매일 다시 열 이유·앱 밖 존재감·퍼지는 장치가 비어 있다.
**지금 = 1.0 심사 통과 대기. 새 기능은 1.0에 안 넣는다.** 1.1은 별도 브랜치에서 진행.

## 1.1 — 무료 개선 (1.0 승인 후 약 5~6주)
- [x] **배경 5종** (브랜치 `feat/1.1-backgrounds`, 2026-10-23) — 결정 변경: 기본 = Nest → **2026-10-24 기본 = Butter**(새 앱 아이콘과 같은 톤), 나머지는 선택. 옛 단색 Midnight는 Midnight Navy 그림이 저장값 이어받음
  - [x] 사용자: 배경 그림 5장 제작 → 원본 `images/backgrounds/`, 런타임 270×480 lossless
  - [x] 파스텔 테마: 배경 위 글자 + 상태바 진갈색(`theme.onPage*`, colorScheme .light). 카드는 다크 유지
  - [x] 대비 4.5:1 테스트(`AppThemeTests`) — Cocoa 보조·강조색 별도 조정
  - [x] 도감 상세 시트·온보딩은 다크 고정 유지, 미발견 카드 불투명화
  - [x] 파스텔 보정: Primary 버튼 윤곽선, 글로우 screen 합성, 탭 tint = `onPageAccent`
  - [x] 카드를 테마색으로 물든 진한 타일로(`theme.cardBackground/cardBackgroundMuted/cardBorder`). 반투명 유리 카드는 사용자 기각(파스텔+검정 = 회색 탁함). 상세 시트·온보딩은 `.nest` 고정
  - [x] CLAUDE.md "다크모드 고정" 규칙 갱신
  - [ ] 탭바: iOS 26 Liquid Glass라 파스텔에선 밝은 유리로 보임(계획은 다크 고정) → 사용자 확인
  - [x] 아이패드 가로용 4:3 배경 5종(사용자 제작, `images/backgrounds/iPad/`) — 창이 세로보다 넓으면 자동 사용
  - [ ] 사용자: 테마 피커 화면 · 아이패드 실화면(시뮬 Cmd+←/→ 회전) 확인
- [x] **동료 반응** (브랜치 `feat/creature-reactions` → main 머지, 2026-10-23) — 사용자 실기기 확인 완료
  - [x] 탭하면 폴짝(`CreatureArt.hop`, 정수 pt 계단) · 말풍선 뜰 때 폴짝 · idle 가끔 길게 쉼(최대 2.5배)
  - [x] 연타(3초 5번, `PokeCounter`) → 성격별 `.pestered` 대사 12성격 × 4줄
  - [ ] 알(부화 전) 탭 반응 여부 결정
- [ ] **등급업 5%** (모든 세계, 전설 제외) + 특수효과 + 전용 문구 공유 카드
  - 보류(2026-10-29): 한 번 만들었다 롤백(`feat/rarity-upgrade`에 보존). 원하는 연출 = **기존 알 깨짐에서 "딸각딸각" 금이 한두 번 더 가다 딱 터짐**. "4초 멈춤"은 이 기능 탓이 아니라 기존 휴식 카운트다운 버그였음(main `35e0df1`에서 수정)
- [ ] **중복 상한 K=5** (모든 세계, 세계 내 미보유가 남아 있을 때만 적용, 다 모으면 해제)
- [ ] `docs/DRAW_ODDS.md` 갱신(등급업 반영 최종확률: C 76 · U 13.5 · R 8.1 · L 2.4) + 앱 확률 안내 카드 75분→100분 불일치 수정
- [ ] **공유 카드**: 처음 뽑은 캐릭터 · 등급업 순간 자동 표시, 도감에서 언제든 공유
- [ ] **리뷰 요청**: 3번째 부화 직후(공유 카드 닫은 다음)
- [ ] **한국어 복원** (`Localizable.ko-orphans-backup.json`)
- [ ] **주간 편지**: 일요일 저녁 로컬 알림 + 앱 안 편지. 집중 0인 주는 삐진 편지
- [ ] **알 식는 연출**: 연출만, 벌칙 없음
- [ ] 대사 규칙: 실패·이탈 순간 = 유저 탓 X, 알이 귀엽게 삐짐 (한국어 번역도 이 기준)
- [ ] 측정: 코드 0 — App Store Connect(다운로드·재방문) + Xcode Organizer(크래시)

## 1.2 — 무료 리텐션 (1.1 다운로드 측정 4주 동안 제작)
- [ ] 사용자: Xcode 메뉴로 Widget Extension 타깃 추가 + App Group (pbxproj 손수정 금지)
- [ ] Live Activity: 금 가는 알 + 남은 시간
- [ ] 홈 위젯: 내 동료/알 + 연속일
- [ ] 잠금화면·제어센터 "집중 시작": 마지막 설정으로 바로 시작
- [ ] 세션 태그: 기본 5개 + 직접 추가, 선택사항(마지막 태그 기억). `FocusSessionRecord` 새 필드는 **옵셔널만** + Supabase 컬럼 추가

## 1.3 — 세계 + 시즌팩 (조건: 1.1 출시 4주 내 다운로드 1,000명)
- [ ] 홈 세계 드롭다운. 알·동료가 있으면 경고 후 리셋(세션 중이든 아니든), 도감 기록·통계는 유지
- [ ] `CreatureSpecies.roll` 세계별 풀 필터(현재 `allCases` 고정) — 기본 세계에서 시즌 캐릭터 안 나오게
- [ ] 시즌팩 = 팩마다 평생소장(비소모성), 5종(C2·U1·R1·L1) + 시즌 알 + 배경
- [ ] 세계 안 부화는 기존 확률 + 등급업 + 중복 상한
- [ ] 구매 전 확률표(최종확률) 화면 — 가이드라인 3.1.1 필수
- [ ] 구매 입구: 드롭다운 잠긴 세계 + 도감 탭 상단 상점. 구매 복원은 상점 + 설정
- [ ] StoreKit 2. `ProAccess` → 팩 소유 확인용으로 전환. 가족 공유 OFF로 시작
- [ ] 예전 Hatcho Pro 계획(커스텀 시간·상세 통계·월드팩 Pro) 폐기 → `제품전략.md` 갱신
- [ ] 미정(나중에): 시즌 주제 · 가격

---

# iPad 대응 (App Review Guideline 4 리젝) — 2026-09-30

## 원인
- 앱이 iPhone 전용(`TARGETED_DEVICE_FAMILY=1`) → iPad에선 **호환 모드**(작은 아이폰 크기 창)로 실행.
- 그 작은 높이에서 화면 하단이 잘림 = 스크롤 불가 고정 레이아웃 문제. **작은 아이폰(SE급)에서도 같은 버그.**

## 결정
- 유니버설 앱으로 전환(`TARGETED_DEVICE_FAMILY="1,2"`), iPad 전 방향 + 멀티태스킹(Split View) 지원.
- 레이아웃 판단은 기기 종류가 아니라 **창 크기**(`AppLayout`) 기준 → Split View 좁은 창도 자동 대응.
- 아이폰 화면은 **바뀌지 않는다**(회귀 금지).

## 작업
- [x] `AppLayout`(열 개수·2단 여부·readableWidth) + `AppLayoutTests` (오케스트레이터)
- [x] device family 1 → "1,2"
- [x] 에이전트 A: Home(타이머·부화 오버레이) — 가로 2단, 작은 높이 스크롤
- [x] 에이전트 B: Collection + Progress — 적응형 그리드, readableWidth
- [x] 에이전트 C: MyPage + Settings + Onboarding + 시트류
- [x] 빌드 + 유닛테스트 — 231/231 통과 (1회, 재시도 없음)
- [x] 1차 시각검수(사용자): iPhone OK · iPad 가로 홈 OK · MyPage/Progress OK
- [x] 2차: iPhone 알 240→260 · iPad 세로 홈 여백6%+알~450+타이머~87pt · 도감 카드 4/6열+내용 배율 · 온보딩 iPad 세로 ×1.39 — 테스트 248 통과
- [x] 2차 시각검수(사용자) — 2026-10-23 실기기 아이패드 OK, 시뮬 iPad Air 11" 가로 5화면 잘림 없음
- [x] App Review 회신 문안 — `docs/APP_REVIEW_NOTES.md` 0번 섹션. 1.0 (7)을 회신 없이 재제출해 2주 정체 → 1.0 (8)로 교체 제출 예정

---

# 하이프 대비 — 보안 하드닝 + 동기화 스케일 (2026-08-09)

## 배경
"사용자가 몰리면 뭐가 취약한가" 감사에서 나온 항목을 정리해 실행한다.
감사 범위: 코드 · 리포 · 라이브 Supabase(`qvaqiuabsplcwfedoklu`) · 빌드 설정.

라이브 규모(작업 시작 시점): auth.users 1 / focus_sessions 102 / hatched_creatures 41 / DB 11MB.
**지금이 스키마 하드닝을 하기에 가장 싼 시점**이라는 게 이번 작업의 전제.

문제없음이 확인된 것: 리포 내 시크릿 0 · `print`/`NSLog` 0건 · 세션은 Keychain(기본) ·
ATS 무효화 없음 · entitlements는 applesignin 하나 · PrivacyInfo 정확 · Package.resolved 커밋됨 ·
Apple nonce 구현 정석(SecRandom + 거부 샘플링, 편향 없음) · RLS 3테이블 4 cmd 완비, anon 정책 0.

---

## 사용자 확인 필요 (내 도구로 접근 불가)
- [ ] **Google 프로바이더** — Auth → Providers. 앱에 Google 로그인이 실제로 없다
      (SDK 미설치 / client ID 플레이스홀더 / identities는 apple 1건).
      서버 스위치가 켜져 있으면 아무도 안 쓰는 인증 경로가 열린 것.
      `Skip nonce check` + 빈 `Authorized Client IDs` 조합이면 타 앱 발급 토큰으로 로그인 가능.
      → **안 쓸 거면 끄는 게 정답**
- [ ] **Max rows** — Project Settings → API. 기본 1000.
      이 값 모르면 부하 테스트가 거짓 합격을 낸다(잘린 응답 = 빨라 보임).
- [ ] Rate Limits — Auth → Rate Limits. (급하지 않음)
- [ ] **프로덕션 DB 마이그레이션 적용 승인** — 무료 플랜이라 브랜치가 없어 모든 DB 변경 = 즉시 프로덕션
- [ ] 워킹 트리 정리 방침 (untracked 113 / modified 61 / deleted 24)

---

## A. 드리프트 해소 — 완료(적용 대기)
- [x] 누락 마이그레이션 2개 파일 복원 (라이브 기록과 md5 일치 검증)
      `20260805060257_create_sync_tables_...` / `20260805060504_drop_redundant_own_policies`
      → **적용 대상 아님.** 이미 `schema_migrations`에 있음. 리포↔프로덕션 동기화 목적
- [x] `20260809100000_drop_duplicate_indexes.sql` 작성
      두 인덱스 정의 동일 확인 · PK/unique 미연결 확인 · 둘 다 `idx_scan=0`
- [ ] 적용 (위험도 낮음, 롤백 2줄)
- [ ] **별건 드리프트**: 리포 `20260630120000_add_companion_mode_premium.sql` vs
      라이브 버전 `20260630221527`. 파일명 리네임 또는 `migration repair` 필요 — 판단 보류

## B. 보안 하드닝 — 4종 전부 프로덕션 적용 완료
- [x] 권한 회수 — anon **0권한**, authenticated는 CRUD 4종만(TRUNCATE/REFERENCES/TRIGGER 제거).
      `alter default privileges`로 신규 테이블 기본값도 좁힘
- [x] `handle_new_user` 예외 안전화 — 중첩 EXCEPTION + `on conflict do nothing` + `raise warning`
- [x] 값 상한 제약 10개 + 미래 timestamp 거부 트리거(PT400)
      CHECK가 `now()`를 못 쓰는 문제는 CHECK(절대경계) + 트리거(now()+1일) 분담으로 해결
- [x] 유저당 쓰기 쿼터 5000행/일 — 카운터 테이블 + 문 단위 트리거(PT429 → HTTP 429)

### 리허설 (격리 스키마 `_rehearsal`, 16항목 전부 PASS → 적용 후 삭제)
브랜치도 CLI도 없어서 라이브 DB 안에 격리 스키마를 만들어 복제 테이블로 실증했다.
가장 중요했던 세 가지 — 전부 추측이 아니라 실행으로 확인:
- **재-upsert가 쿼터를 소모하지 않는다** (`ON CONFLICT DO UPDATE`의 AFTER INSERT 전이 테이블엔
  실제 삽입 행만 들어옴). 5행 재푸시 후 카운터 5 유지, 기존5+신규3 → 8.
  → `syncOnLogin()` 멱등성 보존 확인
- **초과 시 문 전체 롤백**(카운터 증가분 포함) → counter 8→8 / rows 8→8. 재시도 이중 증가 없음
- **트리거 함수 EXECUTE 회수가 쓰기를 막지 않는다** — authenticated로 직접 INSERT해서 확인.
  틀렸으면 전체 쓰기 장애였다. 권한 검사는 CREATE TRIGGER 시점에만 이뤄진다
- RLS 켜진 카운터 테이블에 SECURITY DEFINER 함수가 쓸 수 있음(소유자 RLS 우회) + authenticated는
  카운터 직접 접근 불가(42501)
- 프로덕션 실물 스모크: 실제 유저 id로 insert→검증→delete. 세션 102 원복, 미래시각·값상한 거부 확인
- [x] `delete-account` 함수: CORS 와일드카드 제거(기본 거부 + 허용목록) · POST 강제 · 내부 예외 메시지 비노출
      → 로컬 수정만. 배포 대기
- [x] `START_TAB` 훅을 `#if DEBUG`로 격리 (`CREATURE_GALLERY`와 정책 일치)

## C. 동기화 스케일 — C1 완료 / C2 작업 중
- [x] **C1 페이지네이션** — `.range()` 500행 페이지 + `id` tiebreaker + id 중복제거 +
      `select` 컬럼 명시 + push 청크 분할 + `returning: .minimal`.
      외부 시그니처 4개 불변(C2와 충돌 회피). 순수 로직 22 테스트
- [ ] **C2 실패 표면화 + 지수 백오프/지터** (`try?` 6곳)
- [ ] C3 킬스위치 — DB가 녹아도 동기화를 끌 방법이 앱 업데이트(심사 1~2일)뿐. 보류

## D. 검증 — 완료
- [x] `xcodebuild build` → **BUILD SUCCEEDED**, error 0 (에이전트 전원 종료 후 직렬 1회)
      경고 7건 중 신규 파일 관련 2건은 `SyncModels.toResult()/toCreature()`의 **기존** 경고
      (nonisolated struct → MainActor init 호출). 이번 변경과 무관
- [x] `xcodebuild test -only-testing:EggtimerTests` → **168 passed / 0 failed / 0 skipped**
      (기존 102 + 신규 66: 페이지네이션 22 + 재시도·분류 44)
- [x] `get_advisors` 재실행
      - duplicate_index WARN 2건 **해소됨**
      - 신규 INFO: `write_quota_daily` RLS 켜짐+정책 0 → **의도된 설계**(어떤 API 롤도 접근 불가)
      - leaked password WARN → 이메일 프로바이더 끄면 무의미해짐
      - unused_index INFO 3건 → 유저 1명이라 아직 쿼리가 안 탄 것. 조치 불필요

## 미결 (사람 결정 필요)
- [ ] **이메일 프로바이더 끄기** — 앱에 이메일 로그인 UI 없음, 비밀번호 보유 유저 0명 확인.
      Apple 릴레이 주소는 Apple 프로바이더 소관이라 영향 없음
- [ ] **Anonymous sign-ins 켜져 있는지 확인** — 앱이 안 쓴다. 켜져 있으면 끌 것
- [ ] **Rate limit 상향** — 회원가입/로그인 30건/5분은 하이프 때 제일 먼저 터진다.
      IP별이라도 한국 통신사 NAT로 수천 명이 IP를 공유한다. 정확한 값은 부하 테스트 후
- [ ] **`delete-account` 엣지 함수 배포** — CORS 좁히기·POST 강제·예외 메시지 비노출.
      로컬 수정만 해둠. 실제 JWT로 검증할 수 없어 배포는 보류 — 계정 삭제는 심사 요건이라
      깨지면 곤란하다. 배포 후 앱에서 1회 수동 확인 권장
- [ ] 워킹 트리 정리 / 커밋 방침
- [ ] 마이그레이션 파일명 드리프트: 리포 `20260630120000` vs 라이브 `20260630221527`

## E. 부하 테스트 (후속, 별도 트랙)
감사는 "코드가 취약해 보이는가"만 답한다. "몇 명까지 버티나"는 측정해야 안다.
단, 부하 테스트는 A·B 항목을 **대체하지 않는다** — 정적 권한·로직 결함·악의적 1인 시나리오는
부하로 안 잡힌다. 병렬 트랙으로 간다.
- [ ] Pro 업그레이드 (백업/PITR + 브랜치). **부하 테스트의 선행조건**이지 결론이 아님.
      Free는 공유 컴퓨트라 재현 가능한 숫자가 안 나온다
- [ ] 시딩 스크립트 (유저 N × 기록 M) — Admin API로 유저 생성. OIDC는 스크립트 불가.
      이게 부하 테스트 본체보다 일이 많다
- [ ] k6 시나리오 50→100→250→500→1000, 유저당 0/200/1000건
- [ ] 측정 후 컴퓨트 사이즈 결정 (사이징은 측정 전엔 근거 없음 — 이 지적은 타당)

합격 기준: p95 < 1s / 5xx·429 < 0.5% / CPU < 70% / 데이터 누락 0 / 서버 다운 시 로컬 정상.
안전 수용량 = 통과 최대치의 절반.

---

## 실행 규칙 (이번 작업)
- 에이전트는 `xcodebuild` 금지. 빌드는 메인이 마지막에 직렬 1회
- 에이전트는 `apply_migration`·쓰기 SQL 금지. 적용은 사람 승인 후 메인이 직렬로
- 파일 소유권 분리: C1 = `SyncService`/`SyncModels`, C2 = `SyncCoordinator`
- SourceKit이 "Cannot find type"을 무더기로 뱉는 건 인덱스 문제. 빌드로 판정할 것

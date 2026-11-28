# i18n-core REPORT — Hatcho CJK (ko · ja · zh-Hans)

## 쉬운 요약 (한국어)
- **무엇을 했나**: 앱 안의 모든 글자(버튼·안내문·캐릭터 대사)를 "번역 사전"(String Catalog = `Localizable.xcstrings`, 앱이 언어별 문장을 찾아보는 파일)을 거치도록 바꿨어요. 그동안 캐릭터 대사 253줄은 영어가 코드에 박혀 있어서 번역할 방법이 없었어요.
- **번역할 문장 수**: 441개 (화면 글자 189 + 캐릭터 대사 252 — 대사 253줄 중 1줄은 같은 문장이 두 번 쓰여서 252개).
- **덤으로 찾은 버그**: 하단 탭 이름(Home/Collection/Progress/MyPage)과 부화 확률 카드의 작은 라벨(Base/Higher/Best/75 min+)은 번역이 *안 되는* 방식으로 쓰여 있었어요 → 고쳤어요.
- **결과**: 한국어·일본어·중국어(간체) 441개 전부 번역이 앱에 들어갔고(앱 안에 언어별 폴더 `ko.lproj` 등이 생긴 것 확인), 테스트 278개 모두 통과(실패 0). `feat/i18n-cjk` 브랜치에 커밋·푸시했어요(main에는 아직 안 합침).
- **남은 일**: 맨 아래 "사용자가 할 일" — App Store Connect에 3개 언어 소개글 넣기 + 새 버전 제출.

---

## Phase A — source list ✅
- `i18n/source.json`: **441 keys** = every key of the synced catalog. `SOURCE_READY` created.
  - UI: 189 (Xcode compiler extraction of the Release build + catalog). 4 `#Preview`-only strings excluded ("Today's focus", "1h 24m", "Start timer", "Stop session") — never shown to users.
  - Dialogue: 253 lines → 252 unique keys ("You are closer than you think." is used twice by White Tiger).
  - The brief said "228 catalog keys"; the actual catalog had **186** (now 441 after sync). The unused key `???` was dropped by Xcode's own sync (`Text(isDiscovered ? name : "???")` is verbatim, not a lookup).
- Audit results (user-visible text that bypassed the catalog):
  | Where | Problem | Fixed in phase B |
  |---|---|---|
  | `DialogueCatalog.swift` 253 lines | plain `String` → `Text(line.text)` verbatim | ✅ |
  | `RootTab.title` (tab bar) | `Label(String, …)` = verbatim | ✅ |
  | `HomeView.luckOddsPill("25 min", "Base")` | `String` params → `Text(String)` verbatim | ✅ |
  | Notifications (`FocusNotifier`) | already `String(localized:)`; title "Hatcho" stays | — |
  | Creature / rarity / theme names, alerts, onboarding, a11y | already localizable | — |
  | Info.plist | only `CFBundleDisplayName = Hatcho` (stays), no permission strings | — |
  | Not changed (minor) | chart y-axis `String(format: "%.1fh")` ("2.5h"), DEBUG-only screens | — |

## Phase B — code ✅ (TDD)
- Test first: `ios/EggtimerTests/LocalizationTests.swift` — switches `LocalizedStringResource.locale` so it checks each language without changing the simulator language:
  - app bundle ships `ko`/`ja`/`zh-Hans` · every dialogue line resolves to a translation in each language · English still resolves to the original · tab titles translated · luck-pill labels translated.
- Change (smallest that routes through the catalog, behavior unchanged):
  - `DialogueLine`: stores `resource: LocalizedStringResource`; `text` is computed (`String(localized:)`). `DialogueCatalog` pools take `[LocalizedStringResource]` — the array literals are untouched.
  - `RootTab.title` → `LocalizedStringResource`; `RootView` uses `String(localized:)`.
  - `HomeView.luckOddsPill` params → `LocalizedStringKey`.
- Proof of extraction: `xcodebuild -exportLocalizations` (Xcode's own catalog sync) then produced exactly the 441 keys of `source.json` (0 missing, 0 extra).
- `scripts/i18n_merge.py` — applies `i18n/{lang}.json` → catalog (`state: translated`), Xcode JSON layout, idempotent; `--check` validates only; `--selftest` tests itself.
  Validates: every key in every language, no extra keys, no empty values, placeholder **types and order** match (positional `%1$@` allowed), literal `%%` rules, warns on likely-untranslated English and lost line breaks.

## Phase C — integrate ✅
- Merge: `python3 scripts/i18n_merge.py` → **0 errors**, 2 warnings (`0h` kept as-is in ko & zh-Hans — intended, matches the unlocalized `"%.1fh"` axis ticks). 2nd run: "no change written" (idempotent). Independently re-checked: catalog values = final `{lang}.json` for all 441 keys × 3 languages (0 mismatches).
- String counts in `Localizable.xcstrings` (state `translated`):

  | Language | Translated | UI | Dialogue |
  |---|---|---|---|
  | ko | 441 / 441 | 189 | 252 |
  | ja | 441 / 441 | 189 | 252 |
  | zh-Hans | 441 / 441 | 189 | 252 |
- Languages registration: `xcodebuild build` (separate `-derivedDataPath`) → built `Eggtimer.app` contains `en.lproj`, **`ko.lproj`, `ja.lproj`, `zh-Hans.lproj`** (441 keys each; e.g. Home → 홈 / ホーム / 首页). `knownRegions` in the project still lists only `en`, but it is **not needed** for shipping — `project.pbxproj` not touched. (When Xcode next opens the project it may add the three languages to Project › Info › Localizations by itself; committing that is fine.)
- Unit tests, run once (`-only-testing:EggtimerTests`, dedicated simulator `i18n-core-test` iPhone 17 Pro / iOS 26.5, created and deleted afterwards): **Passed — 278 tests (288 runs incl. parameterized), 0 failed, 0 skipped.** All 5 `LocalizationTests` (14 runs) passed, existing `DialogueCatalogTests` still pass (English unchanged).
- Commit + push: branch `feat/i18n-cjk` (not merged into main).

## 사용자가 할 일 (To-do for you)
1. **App Store Connect에 언어 추가** — 앱 정보 › 현지화에서 한국어 · 일본어 · 중국어(간체) 추가 후, `docs/appstore/ko.md` · `ja.md` · `zh-Hans.md`의 이름 · 부제 · 키워드 · 프로모션 텍스트 · 설명을 그대로 복사해 넣기. (스크린샷은 일단 영어 것을 같이 써도 돼요.)
2. **새 버전 제출** — `feat/i18n-cjk`를 main에 합친 뒤 버전 올리기(예: 1.0.1) + 빌드 번호는 지난번 올린 것보다 크게(거절 메시지가 최신 번호를 알려줘요) → 아카이브 → 심사 제출.
3. **폰에서 한 번 눈으로 확인 (추천)** — 설정 › 앱 › Hatcho › 언어를 한국어/일본어로 바꿔서, 글자가 길어진 곳(통계의 "1시간 24분", 타이머 아래 상태 문구, 포모도로 규칙 안내)이 잘리지 않는지 봐 주세요. 테스트는 번역이 "들어있는지"만 확인하고, 화면에 "예쁘게 들어가는지"는 확인 못 해요.
4. (선택) Xcode에서 프로젝트를 열면 Project › Info › Localizations에 언어 3개가 자동으로 생길 수 있어요 — 그 변경은 커밋해도 괜찮아요.

## For the orchestrator
- `docs/DIALOGUE_SYSTEM.md` still lists localization as future work (not my file).

### Translator doubts checked against code
- zh-Hans "Delete"→注销: correct, the key is only the delete-account confirm button (`MyPageView.swift:106`).
- ja `%lldh`→`%lld時間` width: not on the chart axis (axis uses unlocalized `"%.1fh"`, `ProgressScreen.swift:284`); `%lldh` is only in the Total-focus stat card and session rows — fine.
- zh-Hans "0h" left as is: consistent with the unlocalized axis labels — fine.

### Reply — accidental `--help` write (fixed)
- (1) ✅ `scripts/i18n_merge.py` now parses flags with `argparse` (`--check` | `--selftest`, mutually exclusive). Unknown flags → `error: unrecognized arguments`, **exit 2, nothing written**; `--help` prints usage, exit 0, nothing written; only a bare run writes. `--selftest` now asserts this (`--bogus` ≠ 0, `--check --selftest` ≠ 0, `--help` = 0, no args = write mode). Verified: catalog byte-identical after `--help` and `--bogus`.
- Damage check of the accidental write vs `HEAD`: every original key, comment and `en` value is intact (only `???` is gone — dropped earlier by Xcode's own sync, intended). Catalog had 441 ko / 441 ja / 441 zh-Hans entries from the then-current JSONs.
- (2) ✅ Phase C will re-run the merge as planned; it overwrites every value from the final JSONs (idempotent), so the interim values do not survive.

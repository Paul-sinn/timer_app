# 1.1c — 상점 탭 + 홈 크리스마스 배너 새 문장 (2개)

`i18n/source.json` 끝에 **2개**를 추가했다(654 → 656).
번역은 `i18n/{lang}.json`에 같은 키로 넣고 `python3 scripts/i18n_merge.py`(`--check`로 미리 검사).
`LocalizationTests.tabTitlesAreTranslated`가 `Shop` 탭 이름 번역을 검사한다 → 번역 전엔 그 테스트가 실패한다.

| 키 (= 영어) | 어디에 보이나 | 길이 | 메모 |
|---|---|---|---|
| `Shop` | 탭바 3번째 탭 이름(Home · Collection · **Shop** · Progress · Profile) + 그 탭 맨 위 제목 | SHORT | 유료 월드 팩을 파는 곳. 아이콘 아래 다른 탭 4개와 나란히 → 한 단어로 짧게. |
| `🎄 Christmas World · NEW` | 홈 알 위 작은 캡슐 배너(오른쪽에 `>`와 x 닫기). 누르면 크리스마스 구매 화면. 산 뒤·x로 닫은 뒤·집중/휴식 중엔 숨는다 | SHORT | "Christmas World"는 구매 화면 제목 `%@ World`(Christmas + World)와 같은 이름으로. NEW = 새로 나옴. 🎄와 ` · ` 유지. 좁은 한 줄. |

## 새 문장 없이 처리한 것 (번역 불필요 — 기존 키 재사용)
- 상점 카드 이름 — `%@ World`. 구성 — `%lld new friends · yours forever`(구매 화면 제목 아래와 같은 문장).
- 특가 배지 — `🎄 Christmas price · until %@`(구매 화면과 같은 배지·같은 판정 함수 `World.showsSaleBadge`).
- 가격 버튼 — `Unlock · %@`(구매 화면 버튼과 같은 문장, 누르면 구매 화면이 열린다). 가격을 받는 중 — `Loading price…`. 가격을 못 받으면 — `See what's inside`.
- 산 팩 — `Unlocked`. 다음 팩 자리 — `Coming soon`.
- 복원 — `Restore purchases` + 결과 `Restoring…` / `Restored` / `Nothing to restore` / `Not available right now. Try again later.`(설정 화면 복원과 같은 문구).
- 배너 x 버튼 VoiceOver — iOS가 SF Symbol `xmark`에 붙이는 기본 이름("닫기"). 배너 `>`는 장식.

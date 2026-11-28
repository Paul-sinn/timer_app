# 1.1b — 크리스마스 구매 화면 새 문장 (2개)

`i18n/source.json` 끝에 **2개**를 추가했다(652 → 654). 둘 다 크리스마스 월드 구매 화면(`WorldPackSheet`)에 보인다.
번역은 `i18n/{lang}.json`에 같은 키로 넣고 `python3 scripts/i18n_merge.py`(`--check`로 미리 검사).

| 키 (= 영어) | 어디에 보이나 | 길이 | 메모 |
|---|---|---|---|
| `Hatches from gift boxes` | 구매 화면 제목 아래, 작은 선물상자 알 그림 옆 한 줄 | MEDIUM | 이 월드는 알 대신 선물상자에서 친구가 태어난다. "선물상자"는 `Gift Box Penguin`·1.1 스토어 문구와 같은 단어로. |
| `🎄 Christmas price · until %@` | 구매 버튼("Unlock · 가격") 바로 위 작은 캡슐 배지. 2027-01-02 0시(기기 현지 시각)부터 자동으로 숨는다(1/1까지 보임) | SHORT | `%@` = 마지막 날, 기기 언어로 이미 포맷됨(예: `Jan 1` / `1월 1일` / `1月1日`). 가격 숫자는 문장에 없다. "○% 할인"·"정가 ○○" 같은 말을 더하지 말 것(판 적 없는 정가 = 허위 할인). 🎄 유지. |

## 새 문장 없이 처리한 것 (번역 불필요)
- 실루엣 이름 자리 `???` — 기호라 `Text(verbatim:)`로 썼다(카탈로그 키 아님).
- 실루엣 아래 등급 이름 — 기존 `Common` / `Uncommon` / `Rare` / `Legendary`.
- 실루엣 VoiceOver — 기존 `Undiscovered creature` + 등급 이름("미발견 생명체, 레어").
- 배경 이름 — 기존 `Christmas Eve` / `Snowy Night`. 음악 카드 제목 — 기존 `Focus music`. 곡 이름 — 기존 14곡 키.
- ▶/■ 버튼의 VoiceOver — iOS가 SF Symbol(`play.fill`/`stop.fill`)에 붙이는 기본 이름("재생"/"정지") + 곡 이름.

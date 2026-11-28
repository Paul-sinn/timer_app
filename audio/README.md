# 소리 원본

Higgsfield에서 생성한 원본 소리. **앱 번들에 들어가지 않는다.** 앱에 들어가는 다듬은 파일은
`ios/Eggtimer/Resources/Sounds/`에 있고 `scripts/make_sounds.py`가 만든다(원본은 손대지 않음).

```bash
uv run --with numpy python scripts/make_sounds.py   # ffmpeg·afconvert 필요
```

## ⚠️ 출시 전 확인

- **상업적 사용 권한**: 2026-11-07 Higgsfield **무료 플랜**으로 생성했다. 무료 플랜 결과물을 유료·무료 앱에
  넣어도 되는지 약관을 확인해야 한다(`tasks/todo.md`의 "Higgsfield 상업적 사용 약관 + 플랜" 항목과 같은 문제).
  안 된다면 유료 플랜에서 같은 프롬프트로 다시 뽑아 `audio/source/`의 파일만 바꾸고 스크립트를 다시 돌리면 된다.
- **귀로 확인**: 생성·편집은 파형과 주파수 그림으로만 확인했다. 실기기에서 직접 들어보고 어색하면 바꾼다.

## 파일

| 원본 | 앱 파일 | 쓰는 곳 | 모델 · 길이 · 크레딧 |
|---|---|---|---|
| `crack_a.mp3` | `sfx_crack_small.caf` | 알 금 1~3단계 | mirelo_text_to_audio · 1초 · 0.25 |
| `crack_b.mp3` | `sfx_crack_big.caf` | 알 금 4~5단계 | mirelo_text_to_audio · 1초 · 0.25 |
| `hatch_pop.mp3` | `sfx_hatch_pop.caf` | 부화 임팩트(영상 1.28초) | mirelo_text_to_audio · 2초 · 0.5 |
| `sparkle.mp3` | `sfx_sparkle.caf` | 레어·전설 등장, 진화 | mirelo_text_to_audio · 2초 · 0.5 |
| `focus_loop.mp3` | `music_focus_loop.m4a` | 집중 음악 — 기본 월드(설정에서 켜야 재생) | elevenlabs_music_v2 · 45초 · 2.88 |
| `xmas_focus_loop.flac` | `music_focus_loop_christmas.m4a` | 집중 음악 — 크리스마스 월드 | 직접 합성(아래) · 80초 · 크레딧 없음 |

월드별 곡은 `World.focusMusicTrack`이 정한다(화면에서 월드 이름으로 분기하지 않음). 모든 곡은 같은 형식(44.1kHz 스테레오 AAC)이어야 한다 — `FocusMusic`이 플레이어를 처음 곡 형식으로 한 번만 잇기 때문(`SoundEffectsTests.allMusicTracksShareOneFormat`).

## 크리스마스 집중 음악 (합성)

- Higgsfield 크레딧이 없어 `audio/christmas_draft/make_draft.py`로 직접 합성했다(오르골 멜로디 + 일렉피아노 + 베이스 + 썰매방울 + 로파이 비트). **멜로디는 새로 쓴 것**이라 기존 곡·생성 서비스 약관 문제가 없다. 만든 과정·지시문은 같은 폴더 `BRIEF.md`·`NOTES.md`.
- 원본 `xmas_focus_loop.flac` = 그 스크립트가 낸 `xmas_focus_loop_draft.wav`를 무손실 FLAC로 옮긴 것(디코드한 PCM이 바이트까지 같다, 14MB → 4.9MB).
- `make_sounds.py`는 자르지 않는다(이미 이음매 없는 80초 루프). 음량만 기본 곡과 같은 −20 LUFS로 맞춘다.

## 프롬프트

- crack_a: `A single small eggshell crack: one crisp, short tick-crack of a thin shell, close-up, dry, no reverb, no background noise, cute cozy mobile game sound effect`
- crack_b: `Brittle eggshell cracking: two quick tiny snaps with a light crackle, close-up, dry, clean, no background noise, cute cozy mobile game sound effect`
- hatch_pop: `Egg hatching: the eggshell bursts open with a soft round pop and tiny shell pieces scattering, followed by a short bright cheerful sparkle, cute cozy pixel game, clean, no music, no voice`
- sparkle: `Magical sparkle chime: quick ascending glittery bell tones for a rare reward or level up, cute cozy pixel game, clean, soft short tail, no voice`
- focus_loop (instrumental): `Calm lo-fi chiptune study loop: a soft gentle 8-bit square-wave melody over a warm, mellow lo-fi hip-hop beat with soft kick and brushed snare, light vinyl crackle, about 75 BPM, cozy and unobtrusive for focusing, consistent energy from start to end, no intro, no outro, no big build-ups, no vocals`

## 측정 메모

- 집중 음악: 74.9BPM(박 0.8011초), 4마디(12.82초)마다 짧게 쉬는 구간(8.27~9.52초, 21.06~22.33초).
  쉬는 구간 한가운데(8.90초)부터 32박(25.64초)을 잘라 루프로 만든다. 원곡 -14.2 LUFS → -20 LUFS로 낮춤.
- crack_a는 원본이 아주 작다(최대 -30.6dB). 또렷한 두 번째 클릭만 잘라 키웠다.

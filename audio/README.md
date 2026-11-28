# 소리 원본

Higgsfield에서 생성한 원본 소리. **앱 번들에 들어가지 않는다.** 앱에 들어가는 다듬은 파일은
`ios/Eggtimer/Resources/Sounds/`에 있고 `scripts/make_sounds.py`가 만든다(원본은 손대지 않음).

```bash
uv run --with numpy python scripts/make_sounds.py   # ffmpeg·afconvert 필요
```

## ⚠️ 출시 전 확인

- **상업적 사용 권한 (2026-11-28 확인, 문제 없음)**: 2026-11-07 Higgsfield **무료 플랜**으로 생성했다.
  공식 도움말 "Who owns my generations and can I use them commercially"
  (https://higgsfield.ai/creator-hub/help-center/account-and-privacy/who-owns-my-generations-and-can-i-use-them-commercially)
  기준으로 상업적 사용 권한은 **플랜과 무관**하다(약관 4.4: Higgsfield는 생성물 소유권을 주장하지 않음 · 5.2(i)는 서비스
  자체를 되파는 것만 제한). 오디오라 워터마크 문제도 없다.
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
| `classic_grass_wind_a.mp3` | `music_grass_wind_a.m4a` | 집중 음악 — 기본 · Meadow Breeze 1 | PixelLab · 90초 → 67.6초(20마디) |
| `classic_grass_wind_b.mp3` | `music_grass_wind_b.m4a` | 집중 음악 — 기본 · Meadow Breeze 2 | PixelLab · 92초 → 53.3초(16마디) |
| `classic_ocean_waves_a.mp3` | `music_ocean_waves_a.m4a` | 집중 음악 — 기본 · Ocean Waves 1 | PixelLab · 153초 → 123.4초(36마디) |
| `classic_ocean_waves_b.mp3` | `music_ocean_waves_b.m4a` | 집중 음악 — 기본 · Ocean Waves 2 | PixelLab · 184초 → 137.1초(40마디) |
| `classic_rain_a.mp3` | `music_rain_a.m4a` | 집중 음악 — 기본 · Rainy Day 1 | PixelLab · 156초 → 109.7초(32마디) |
| `classic_rain_b.mp3` | `music_rain_b.m4a` | 집중 음악 — 기본 · Rainy Day 2 | PixelLab · 147초 → 109.7초(32마디) |
| `xmas_fireplace_a.mp3` | `music_fireplace_a.m4a` | 집중 음악 — 크리스마스 · Fireplace 1 | PixelLab · 98초 → 67.2초(20마디) |
| `xmas_fireplace_b.mp3` | `music_fireplace_b.m4a` | 집중 음악 — 크리스마스 · Fireplace 2 | PixelLab · 91초 → 54.1초(16마디) |
| `xmas_snowy_wind_a.mp3` | `music_snowy_wind_a.m4a` | 집중 음악 — 크리스마스 · Snowy Woods 1 | PixelLab · 90초 → 56.5초(16마디) |
| `xmas_snowy_wind_b.mp3` | `music_snowy_wind_b.m4a` | 집중 음악 — 크리스마스 · Snowy Woods 2 | PixelLab · 93초 → 70.6초(20마디) |
| `xmas_sleigh_bells_a.mp3` | `music_sleigh_bells_a.m4a` | 집중 음악 — 크리스마스 · Sleigh Bells 1 | PixelLab · 90초 → 52.6초(16마디) |
| `xmas_sleigh_bells_b.mp3` | `music_sleigh_bells_b.m4a` | 집중 음악 — 크리스마스 · Sleigh Bells 2 | PixelLab · 90초 → 52.6초(16마디) |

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

## PixelLab 곡 12개 (2026-11-28)

- 사용자가 PixelLab에서 만든 곡을 **그대로** 쓴다(다시 생성하지 않음). 초안 폴더 `audio/bgm_drafts/`의 한글 파일명을 ASCII로 바꿔 `audio/source/`에 복사했다.
- **상업적 사용**: PixelLab 안내 = 생성물은 사용자 소유, 유료 앱에 써도 된다(구독 등급 무관). 약관 https://pixellab.ai/termsofservice
- 반복 만들기(`make_sounds.py`의 `find_loop`): 음악은 바꾸지 않고 마디 경계에서만 자른다. 박자는 onset 자기상관으로 잰다(생성 때 지정한 BPM과 다른 곡이 있다: 풀바람 A 71.0 · 벽난로 A 71.4 · 벽난로 B 71.0 · 썰매방울 A/B 73.1/73.0). 4마디 구절 단위로, 도입·끝 마디를 뺀 범위에서 처음 마디와 끝 마디 소리가 가장 닮은 쌍을 고르고(긴 루프 우선), 끝을 ±40ms 안에서 맞춘 뒤 1마디를 equal-power로 섞는다. 음량 −20 LUFS, 44.1kHz 스테레오 AAC(다른 곡과 같은 형식).
- 검사: 이음매(끝→처음) 샘플 차이가 곡 안 99% 변화보다 작음(스크립트가 assert), 섞는 첫 2초 음량은 곡 중간값 대비 −0.7~+1.8dB.

| 곡 | PixelLab song_id |
|---|---|
| `classic_grass_wind_a` | b76eaa6a-4d34-4956-902c-f5aad160a867 |
| `classic_grass_wind_b` | 51f656ce-404a-4ffe-8698-b621eff9c622 |
| `classic_ocean_waves_a` | a62234ed-3b75-45c0-b1e5-5a821a56892a |
| `classic_ocean_waves_b` | b0ecb7d2-46a9-4699-86aa-f86a4dab61bb |
| `classic_rain_a` | 6b85db09-8306-4871-bf67-bcfbbb2a785d |
| `classic_rain_b` | 2b26afad-eeaa-470b-bdd5-4897ce0321ce |
| `xmas_fireplace_a` | 1b668e4a-9aee-49dd-a423-fa23591aa0f4 |
| `xmas_fireplace_b` | b2d8b9e0-a90f-4878-b4b6-50bd56c21a5d |
| `xmas_snowy_wind_a` | f2c40f17-54ec-446c-a8aa-9ad4f3cc56d7 |
| `xmas_snowy_wind_b` | 73ba267a-5efa-49e6-aae0-a6891046b540 |
| `xmas_sleigh_bells_a` | 79fa7b6a-97ee-49fe-9587-53a587d67e70 |
| `xmas_sleigh_bells_b` | 9a683ab7-1989-46ba-8509-3f6723727130 |

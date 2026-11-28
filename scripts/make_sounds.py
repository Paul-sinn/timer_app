#!/usr/bin/env python3
"""
Higgsfield에서 뽑은 원본 소리(audio/source/*.mp3)를 앱에 넣을 파생본으로 다듬는다.

실행: uv run --with numpy python scripts/make_sounds.py   (ffmpeg·afconvert 필요)

- 효과음: 원본에서 실제 소리가 난 구간만 잘라내고(앞 무음 제거 = 눌렀을 때 바로 들림),
  끝을 짧게 페이드아웃해 "뚝" 끊기는 잡음을 없앤 뒤 최대 음량을 맞춘다.
  → ios/Eggtimer/Resources/Sounds/sfx_*.caf (16bit PCM 모노, 압축 없음 = 재생 지연 없음)
- 집중 음악: 75BPM, 4마디(12.82초)마다 짧게 쉬는 구간이 있는 곡이다. 쉬는 구간 한가운데서
  32박(2구절, 25.6초)을 잘라 루프로 만든다. 이음매는 쉬는 구간에 오므로 귀에 덜 띈다.
  끝의 50ms를 처음 50ms에 겹쳐 섞어(crossfade) 이음매 파형을 이어 붙인다.
  → ios/Eggtimer/Resources/Sounds/music_focus_loop.m4a (AAC 스테레오)
- 크리스마스 집중 음악: audio/christmas_draft/make_draft.py가 합성한 80초 곡(이미 이음매 없는 루프)을
  무손실 FLAC로 보관한 것. 자르지 않고 음량만 기본 곡과 같게(-20 LUFS) 맞춘다.
  → ios/Eggtimer/Resources/Sounds/music_focus_loop_christmas.m4a
- 원본은 손대지 않는다. 시간·음량 값은 원본 파형을 재서 정했다(스크립트 아래 주석).
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "audio", "source")
OUT = os.path.join(ROOT, "ios", "Eggtimer", "Resources", "Sounds")
SR = 44100

# 이름 → (원본, 시작초, 끝초, 목표 최대음량 dBFS, 끝 페이드초)
# 시작·끝은 10ms 단위 피크 측정으로 정했다:
#   crack_a: 클릭 두 개(0.09s, 0.38s)뿐이고 매우 작다(-30.6dB). 또렷한 두 번째 클릭만 쓴다 → 작은 "딱".
#   crack_b: 0.08s 한 번 + 0.17~0.23s 잔금 → "딱-찌직". 끝(0.95s~)의 잡음은 버린다.
#   hatch_pop: 1.12s·1.16s 작은 갈라짐 뒤 1.27s 큰 "팡". 큰 소리가 클립 시작 30ms 안에 오게 자른다
#              (부화 임팩트 순간에 바로 재생하므로).
#   sparkle: 앞 1.3초는 작은 반짝임, 뒤로 갈수록 종소리가 커진다. 2초 끝에서도 울리고 있어 페이드로 닫는다.
SFX = {
    "sfx_crack_small": ("crack_a.mp3", 0.36, 0.56, -8.0, 0.08),
    "sfx_crack_big": ("crack_b.mp3", 0.06, 0.36, -5.0, 0.08),
    "sfx_hatch_pop": ("hatch_pop.mp3", 1.24, 1.62, -2.0, 0.12),
    "sfx_sparkle": ("sparkle.mp3", 0.00, 2.00, -7.0, 0.35),
}

MUSIC_SRC = "focus_loop.mp3"
BEAT = 0.8011          # 초. 자기상관으로 잰 박 길이(74.9BPM)
LOOP_BEATS = 32        # 2구절
LOOP_START = 8.90      # 첫 쉬는 구간(8.27~9.52s) 한가운데
CROSSFADE = 0.05
MUSIC_LUFS = -20.0     # 배경으로 깔리게 원본(-14.2)보다 낮춘다
XMAS_SRC = "xmas_focus_loop.flac"   # 72BPM 24마디 = 정확히 80초, 끝 꼬리를 앞에 접어 넣은 루프(NOTES.md)


def decode(name, channels):
    raw = subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-i", os.path.join(SRC, name),
         "-ac", str(channels), "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, channels).copy()


def write_wav(path, x):
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(x.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def peak_db(x):
    return 20 * np.log10(np.abs(x).max() + 1e-12)


def make_sfx(name, src, start, end, target_db, fade):
    x = decode(src, 1)[int(start * SR):int(end * SR)]
    pre = int(0.003 * SR)                       # 3ms 페이드인: 자른 지점의 클릭 방지
    x[:pre] *= np.linspace(0, 1, pre)[:, None]
    f = int(fade * SR)
    x[-f:] *= np.linspace(1, 0, f)[:, None] ** 2
    x *= 10 ** ((target_db - peak_db(x)) / 20)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        write_wav(wav, x)
        out = os.path.join(OUT, name + ".caf")
        subprocess.run(["afconvert", "-f", "caff", "-d", "LEI16@44100", "-c", "1", wav, out], check=True)
    # 자가검사: 길이·음량이 의도대로인가
    assert abs(len(x) / SR - (end - start)) < 0.01, name
    assert abs(peak_db(x) - target_db) < 0.1, name
    print(f"{name}.caf  {len(x) / SR:.2f}s  peak {peak_db(x):.1f}dBFS")


def loudness(x):
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "m.wav")
        write_wav(wav, x)
        log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", wav, "-af", "ebur128", "-f", "null", "-"],
                             capture_output=True, text=True).stderr
    return float([l for l in log.splitlines() if l.strip().startswith("I:")][-1].split()[1])


def make_music():
    x = decode(MUSIC_SRC, 2)
    s, n, c = int(LOOP_START * SR), int(round(LOOP_BEATS * BEAT * SR)), int(CROSSFADE * SR)
    assert s + n + c <= len(x), "원본 곡이 루프보다 짧다"
    loop = x[s:s + n].copy()
    ramp = np.linspace(0, 1, c)[:, None]
    # 루프 끝 다음에 올 원래 소리(x[s+n:s+n+c])를 처음 c샘플에 섞는다 → 끝→처음이 원곡처럼 이어진다
    loop[:c] = loop[:c] * ramp + x[s + n:s + n + c] * (1 - ramp)
    write_music(loop, "music_focus_loop")


def make_christmas_music():
    loop = decode(XMAS_SRC, 2)
    assert abs(len(loop) / SR - 80.0) < 0.001, "크리스마스 곡은 정확히 80초 루프여야 한다"
    write_music(loop, "music_focus_loop_christmas")


def write_music(loop, name):
    """음량을 MUSIC_LUFS로 맞추고 이음매를 검사한 뒤 AAC m4a로 쓴다. 모든 곡이 같은 형식(44.1kHz 스테레오)."""
    n = len(loop)
    loop *= 10 ** ((MUSIC_LUFS - loudness(loop)) / 20)
    loop = np.clip(loop, -0.98, 0.98)
    # 자가검사: 이음매(끝 샘플 → 첫 샘플) 점프가 곡 안의 보통 샘플 간 변화 수준인가
    seam = np.abs(loop[0] - loop[-1]).max()
    typical = np.percentile(np.abs(np.diff(loop, axis=0)), 99)
    assert seam <= typical, f"이음매 점프 {seam:.4f} > 곡 안 99% 변화 {typical:.4f}"
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "m.wav")
        write_wav(wav, loop)
        out = os.path.join(OUT, name + ".m4a")
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "128000", wav, out], check=True)
    print(f"{name}.m4a  {n / SR:.2f}s  seam {seam:.4f} (곡 안 99%: {typical:.4f})  "
          f"{os.path.getsize(out) // 1024}KB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, args in SFX.items():
        make_sfx(name, *args)
    make_music()
    make_christmas_music()

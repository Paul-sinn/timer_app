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
- PixelLab 곡 12개(기본 6·크리스마스 6): 앞뒤에 도입·마무리가 있는 90~184초 곡이다. 음악은 그대로 두고
  마디 경계에서만 잘라 반복 루프로 만든다(find_loop): 박자를 onset 자기상관으로 재고(곡의 BPM은 힌트),
  도입·끝 마디를 뺀 범위에서 "시작 마디 ↔ 끝 마디" 소리가 가장 닮은 쌍을 고른 뒤(긴 루프 우선),
  끝을 ±40ms 안에서 onset 상관으로 미세 정렬하고 끝 다음 1마디를 처음 1마디에 equal-power로 섞는다.
  → ios/Eggtimer/Resources/Sounds/music_<이름>.m4a
- 원본은 손대지 않는다. 시간·음량 값은 원본 파형을 재서 정했다(스크립트 아래 주석).

실행: uv run --with numpy python scripts/make_sounds.py [만들 이름 ...]   (이름 없으면 전부)
"""
import os
import sys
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

# PixelLab 곡 → (원본, 생성 때 지정한 BPM). 실제 박자는 측정값을 쓴다(지정값과 1~1.5% 다른 곡이 있다:
# 풀바람 A 71.0 · 벽난로 A 71.4 · 벽난로 B 71.0 · 썰매방울 A 73.1 · 썰매방울 B 73.0).
SONG_LOOPS = {
    "music_grass_wind_a": ("classic_grass_wind_a.mp3", 72),
    "music_grass_wind_b": ("classic_grass_wind_b.mp3", 72),
    "music_ocean_waves_a": ("classic_ocean_waves_a.mp3", 70),
    "music_ocean_waves_b": ("classic_ocean_waves_b.mp3", 70),
    "music_rain_a": ("classic_rain_a.mp3", 70),
    "music_rain_b": ("classic_rain_b.mp3", 70),
    "music_fireplace_a": ("xmas_fireplace_a.mp3", 72),
    "music_fireplace_b": ("xmas_fireplace_b.mp3", 72),
    "music_snowy_wind_a": ("xmas_snowy_wind_a.mp3", 68),
    "music_snowy_wind_b": ("xmas_snowy_wind_b.mp3", 68),
    "music_sleigh_bells_a": ("xmas_sleigh_bells_a.mp3", 74),
    "music_sleigh_bells_b": ("xmas_sleigh_bells_b.mp3", 74),
}
# 루프 길이: 4마디(구절) 단위만 — 곡들의 닮음 점수가 16·20·24·28·32마디에서 봉우리(구절이 4마디라서).
# 가능한 가장 긴 루프의 60% 이상 중 최고 점수에서 0.03 안이면 더 긴 쪽을 고른다(곡을 많이 쓰기).
PHRASE_BARS, MIN_LOOP_SHARE, SCORE_SLACK = 4, 0.6, 0.03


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


def onset_env(mono, hop):
    """박 찾기용 onset 세기(스펙트럼 증가량). 느린 변화는 빼서 타격만 남긴다."""
    n = 2048
    frames = np.lib.stride_tricks.sliding_window_view(mono, n)[::hop] * np.hanning(n).astype(np.float32)
    mag = np.log1p(10 * np.abs(np.fft.rfft(frames, axis=1)))
    flux = np.concatenate([[0], np.maximum(0, np.diff(mag, axis=0)).sum(axis=1)])
    flux -= np.convolve(flux, np.ones(16) / 16, mode="same")
    return np.maximum(flux, 0), SR / hop


def measure_bpm(env, fps, hint):
    """32박 거리의 자기상관 봉우리(힌트 ±3%)를 포물선 보간 → 박 길이 오차가 32배 작아진다."""
    e = env - env.mean()
    lag = 32 * 60 / hint * fps
    lo, hi = int(lag * 0.97), int(lag * 1.03) + 2
    c = np.array([np.dot(e[:-k], e[k:]) / (len(e) - k) for k in range(lo, hi)])
    i = int(np.argmax(c))
    d = 0.5 * (c[i - 1] - c[i + 1]) / (c[i - 1] - 2 * c[i] + c[i + 1]) if 0 < i < len(c) - 1 else 0
    return 32 * 60 * fps / (lo + i + d)


def band_spectrogram(mono, hop=512, n=2048, nb=48):
    """60Hz~12kHz 48개 로그 대역 세기(log) — 두 구간이 "같은 소리"인지 비교용."""
    frames = np.lib.stride_tricks.sliding_window_view(mono, n)[::hop] * np.hanning(n).astype(np.float32)
    mag = np.abs(np.fft.rfft(frames, axis=1))
    f = np.fft.rfftfreq(n, 1 / SR)
    edges = np.geomspace(60, 12000, nb + 1)
    bands = np.stack([mag[:, (f >= edges[i]) & (f < edges[i + 1])].sum(axis=1) for i in range(nb)], axis=1)
    return np.log1p(bands), SR / hop


def find_loop(mono, bpm_hint):
    """(시작 샘플, 끝 샘플, 1마디 샘플, 측정 BPM, 닮음 점수). 루프 = x[시작:끝], 끝 다음 1마디를 처음에 섞는다."""
    env, efps = onset_env(mono, 256)
    bpm = measure_bpm(env, efps, bpm_hint)
    beat, bar = 60 / bpm, 240 / bpm
    beat_f = beat * efps
    phase = max(np.arange(0, beat_f, 0.25),
                key=lambda p: env[np.round(np.arange(p, len(env) - 1, beat_f)).astype(int)].sum())
    t0 = phase / efps                                    # 첫 박(초)
    n_bars = int((len(mono) / SR - t0) / bar)
    rms = np.array([np.sqrt(np.mean(mono[int((t0 + i * bar) * SR):int((t0 + (i + 1) * bar) * SR)] ** 2))
                    for i in range(n_bars)])
    last_loud = int(np.where(rms >= 0.6 * np.median(rms))[0][-1])
    end_limit = t0 + last_loud * bar                     # 마무리(작아지는 마디)는 크로스페이드 재료로도 안 쓴다

    spec, sfps = band_spectrogram(mono)

    def likeness(a, b):
        i, j, n = round(a * sfps), round(b * sfps), round(bar * sfps)
        A, B = spec[i:i + n] - spec[i:i + n].mean(), spec[j:j + n] - spec[j:j + n].mean()
        return float((A * B).sum() / np.sqrt((A * A).sum() * (B * B).sum()))

    cands = []                                           # (마디 수, 점수, 시작초)
    for start_beat in range(32):                         # 시작 = 처음 8마디 안의 박(도입부 건너뛰기 포함)
        s = t0 + start_beat * beat
        for nb in range(PHRASE_BARS, n_bars + 1, PHRASE_BARS):
            if s + (nb + 1) * bar > end_limit + 1e-6:
                break
            cands.append((nb, likeness(s, s + nb * bar), s))
    longest = max(c[0] for c in cands)
    cands = [c for c in cands if c[0] >= MIN_LOOP_SHARE * longest]
    top = max(c[1] for c in cands)
    nb, score, s = max((c for c in cands if c[1] >= top - SCORE_SLACK), key=lambda c: (c[0], c[1]))
    e = s + nb * bar
    # 미세 정렬: 끝 위치를 ±40ms 안에서 옮겨 처음 1마디와 onset이 가장 잘 겹치는 곳(1.45ms 단위)
    fine, ffps = onset_env(mono, 64)
    i0, n = round(s * ffps), round(bar * ffps)
    shifts = range(-round(0.04 * ffps), round(0.04 * ffps) + 1)
    best = max(shifts, key=lambda d: float(np.dot(fine[i0:i0 + n], fine[round(e * ffps) + d:round(e * ffps) + d + n])))
    e += best / ffps
    return round(s * SR), round(e * SR), round(bar * SR), bpm, score


def make_song_loop(name, src, bpm_hint):
    x = decode(src, 2)
    s, e, bar, bpm, score = find_loop(x.mean(axis=1), bpm_hint)
    assert e + bar <= len(x)
    loop = x[s:e].copy()
    t = np.linspace(0, np.pi / 2, bar)[:, None]
    # equal-power: 끝 다음 마디(x[e:])가 처음 마디(x[s:])로 넘어간다 → 끝 샘플 다음이 원곡처럼 x[e]로 이어진다
    loop[:bar] = x[s:s + bar] * np.sin(t) + x[e:e + bar] * np.cos(t)
    print(f"{name}: {bpm:.2f}BPM (지정 {bpm_hint}) · {s / SR:.2f}~{e / SR:.2f}s 사용 = {(e - s) / SR:.1f}초 "
          f"({(e - s) / bar:.0f}마디, 원곡 {len(x) / SR:.0f}초) · 이음매 닮음 {score:.2f}")
    write_music(loop, name)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = set(sys.argv[1:])

    def wanted(name):
        return not only or name in only

    for name, args in SFX.items():
        if wanted(name):
            make_sfx(name, *args)
    if wanted("music_focus_loop"):
        make_music()
    if wanted("music_focus_loop_christmas"):
        make_christmas_music()
    for name, (src, bpm) in SONG_LOOPS.items():
        if wanted(name):
            make_song_loop(name, src, bpm)

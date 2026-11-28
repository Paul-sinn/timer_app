#!/usr/bin/env python3
"""
크리스마스 집중 음악 '초안' — 합성으로 분위기만 확인하는 스케치(최종 음원 아님).
오르골 멜로디 + 일렉피아노 화음 + 베이스 + 아주 작은 썰매방울 + 로파이 비트 + LP 잡음.
F장조, 72 BPM, 24마디(정확히 80초), 이음매 없는 루프.

사용: uv run --with numpy --with scipy python audio/christmas_draft/make_draft.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import butter, lfilter, resample_poly, sosfilt

SR, BPM, BARS = 44100, 72, 24
SPB = round(60 / BPM * SR)          # 박당 샘플 36750 (정수 → 루프 길이 정확)
N = BARS * 4 * SPB                  # 루프 길이(샘플)
TAIL = 8 * SR                       # 루프 끝을 넘는 꼬리 → 앞쪽으로 접어 넣는다
HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(7)
TARGET_LUFS, PEAK_DB = -18.0, -1.0


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def t_(sec):
    return np.arange(int(sec * SR)) / SR


# ---------- 악기 ----------
def tine(f):                        # 오르골/첼레스타: 사인 + 비정수배 배음, 빠른 어택, 지수 감쇠, 살짝 디튠
    t = t_(3.0)
    tau = 0.9 * (880 / f) ** 0.3
    s = 0.5 * (np.sin(2 * np.pi * f * t) + np.sin(2 * np.pi * f * 2 ** (4 / 1200) * t + 0.3))
    s += 0.22 * np.sin(2 * np.pi * f * 2.756 * t) * np.exp(-t / (tau * 0.35))
    s += 0.07 * np.sin(2 * np.pi * f * 5.404 * t) * np.exp(-t / (tau * 0.15))
    return s * np.exp(-t / tau) * np.minimum(1, t / 0.002)


def epiano(f, dur):                 # 로즈 느낌: FM 사인(어택 때만 밝게) + 작은 종소리 배음
    t = t_(dur + 0.6)
    idx = 1.4 * np.exp(-t / 0.18) + 0.25
    s = np.sin(2 * np.pi * f * t + idx * np.sin(2 * np.pi * f * t))
    s += 0.08 * np.sin(2 * np.pi * f * 7.0 * t) * np.exp(-t / 0.06)
    env = np.exp(-t / 2.2) * np.minimum(1, t / 0.006) * np.clip((dur + 0.6 - t) / 0.6, 0, 1)
    return s * env


def bass(f, dur):
    t = t_(dur + 0.3)
    s = np.sin(2 * np.pi * f * t) + 0.15 * np.sin(4 * np.pi * f * t)
    return s * np.exp(-t / 1.5) * np.minimum(1, t / 0.02) * np.clip((dur + 0.3 - t) / 0.3, 0, 1)


def kick():                         # 먹먹한 킥: 피치가 떨어지는 사인
    t = t_(0.4)
    f = 45 + 65 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.18) * np.minimum(1, t / 0.002)


def brush():                        # 브러시 스네어: 짧은 잡음(버스에서 대역 필터)
    t = t_(0.3)
    return rng.standard_normal(len(t)) * np.exp(-t / 0.07) * np.minimum(1, t / 0.004)


def jingle():                       # 썰매방울: 작은 금속 타격 4개가 35ms 안에 겹침
    out = np.zeros(int(0.25 * SR))
    for _ in range(4):
        off = int(rng.uniform(0, 0.035) * SR)
        t = np.arange(len(out) - off) / SR
        s = 0.5 * np.diff(rng.standard_normal(len(t)), prepend=0) * np.exp(-t / 0.03)
        for _ in range(3):
            s += 0.3 * np.sin(2 * np.pi * rng.uniform(5000, 9000) * t + rng.uniform(0, 6)) * np.exp(-t / 0.05)
        out[off:] += s * rng.uniform(0.5, 1)
    return out


# ---------- 악보 (오리지널) ----------
A5, Bb5, C6, D6, E6, F6, G6, A6, G5 = 81, 82, 84, 86, 88, 89, 91, 93, 79
CHORDS = {   # 보이싱(MIDI), 베이스 음
    "F": ([53, 57, 60, 64], 41), "Dm": ([50, 53, 57, 60], 38), "Bb": ([53, 57, 58, 62], 46),
    "C": ([52, 55, 60, 62], 48), "Am": ([52, 55, 57, 60], 45), "Gm": ([55, 58, 62, 65], 43),
}
PROG = ("F Dm Bb C F Dm Bb C "        # A
        "F Am Bb C Dm Am Bb C "        # B
        "F Dm Bb C F Am Gm C").split()  # A' (V로 끝나 다시 I로)
M1 = [(0, A5, 1), (1, C6, 1), (2, F6, 1.5), (3.5, E6, .5)]
M2 = [(0, D6, 1.5), (1.5, C6, .5), (2, A5, 2)]
M3 = [(0, Bb5, 1), (1, D6, 1), (2, F6, 1), (3, D6, 1)]
M4 = [(0, E6, 1.5), (1.5, D6, .5), (2, C6, 2)]
MELODY = [M1, M2, M3, M4,
          [(0, A5, 1), (1, C6, 1), (2, F6, 1), (3, G6, 1)],
          [(0, A6, 1.5), (1.5, G6, .5), (2, F6, 1), (3, D6, 1)],
          [(0, D6, 1), (1, F6, .5), (1.5, D6, .5), (2, Bb5, 2)],
          [(0, C6, 1), (1, E6, 1), (2, G6, 2)],
          [(0, F6, 2), (2, C6, 1), (3, A5, 1)],
          [(0, E6, 1), (1, C6, 1), (2, A5, 2)],
          [(0, D6, .5), (.5, F6, .5), (1, F6, 1), (2, D6, 1), (3, C6, 1)],
          [(0, G5, 1), (1, C6, 1), (2, E6, 2)],
          [(0, F6, 1), (1, E6, .5), (1.5, D6, .5), (2, A5, 2)],
          [(0, C6, 1), (1, E6, 1), (2, A6, 2)],
          [(0, G6, 1), (1, F6, 1), (2, D6, 1), (3, Bb5, 1)],
          [(0, C6, 1), (1, D6, 1), (2, E6, 1), (3, G6, 1)],
          M1, M2, M3, M4,
          [(0, C6, 1), (1, F6, 1), (2, A6, 1), (3, G6, 1)],
          [(0, E6, 1.5), (1.5, C6, .5), (2, A5, 2)],
          [(0, Bb5, 1), (1, D6, 1), (2, G6, 1), (3, F6, 1)],
          [(0, E6, 1.5), (1.5, D6, .5), (2, C6, 1), (3, G5, 1)]]   # G5 → 첫 마디 A5로 이어짐
assert len(PROG) == len(MELODY) == BARS


# ---------- 렌더 ----------
def bus():
    return np.zeros((2, N + TAIL))


def put(b, sig, start, pan=0.0):
    start = max(0, int(start))
    s = sig[: b.shape[1] - start]
    b[0, start:start + len(s)] += s * np.cos((pan + 1) * np.pi / 4)
    b[1, start:start + len(s)] += s * np.sin((pan + 1) * np.pi / 4)


def human():
    return rng.normal(0, 0.006) * SR


box, keys, low, kik, snr, bel = (bus() for _ in range(6))
for bar, (ch, mel) in enumerate(zip(PROG, MELODY)):
    b0 = bar * 4 * SPB
    for beat, m, _ in mel:
        put(box, tine(hz(m)) * rng.uniform(0.85, 1.0), b0 + beat * SPB + human(), rng.uniform(-0.3, 0.3))
    voices, root = CHORDS[ch]
    for i, m in enumerate(voices):          # 살짝 스트럼
        put(keys, epiano(hz(m), 4 * 60 / BPM - 0.1), b0 + i * 0.012 * SR, (-0.4, -0.15, 0.15, 0.4)[i])
    for beat in (0, 2):
        put(low, bass(hz(root), 2 * 60 / BPM - 0.1), b0 + beat * SPB)
        put(kik, kick(), b0 + beat * SPB + human())
        put(snr, brush() * rng.uniform(0.8, 1), b0 + (beat + 1) * SPB + human(), 0.1)
    if bar % 2 == 1:                        # 홀수 마디의 2·4박 뒷박에만 썰매방울
        for beat in (1.5, 3.5):
            put(bel, jingle(), b0 + beat * SPB + human(), rng.choice([-0.5, 0.5]))

# 트레몰로 + 오토팬(4.5Hz × 80초 = 360회 → 루프 경계에서도 위상이 맞는다)
lfo = 0.12 * np.sin(2 * np.pi * 4.5 * np.arange(N + TAIL) / SR)
keys *= np.stack([1 + lfo, 1 - lfo])


def fold(b):                                # 루프 끝을 넘은 꼬리를 앞쪽에 더한다
    out = b[:, :N].copy()
    out[:, :TAIL] += b[:, N:]
    return out


def periodic(fn, x):                        # 상태 있는 처리(필터·리버브)를 루프 두 바퀴에 돌려 두 번째만 사용
    return fn(np.concatenate([x, x], axis=1))[:, N:]


def filt(sos):
    return lambda x: sosfilt(sos, x, axis=1)


box, keys, low, kik = map(fold, (box, keys, low, kik))
snr = periodic(filt(butter(2, [300, 3000], "bandpass", fs=SR, output="sos")), fold(snr))
bel = periodic(filt(butter(2, 3000, "highpass", fs=SR, output="sos")), fold(bel))
kik = periodic(filt(butter(2, 2500, "lowpass", fs=SR, output="sos")), kik)

# LP 잡음: 드문 딸깍 + 아주 작은 히스
crk = np.zeros((2, N))
k = rng.poisson(5 * N / SR)
crk[rng.integers(0, 2, k), rng.integers(0, N, k)] = rng.uniform(-1, 1, k) * rng.uniform(0.2, 1, k)
crk += 0.02 * rng.standard_normal((2, N))
crk = periodic(filt(butter(2, [500, 4000], "bandpass", fs=SR, output="sos")), crk)


# ---------- 라우드니스(BS.1770 K-가중 + 게이팅) ----------
def kweight(x):
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K, Vh = np.tan(np.pi * f0 / SR), 10 ** (G / 20)
    Vb, a0 = Vh ** 0.4996667741545416, 1 + K / Q + K * K
    x = lfilter([(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0],
                [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=1)
    f0, Q = 38.13547087602444, 0.5003270373238773
    K = np.tan(np.pi * f0 / SR)
    a0 = 1 + K / Q + K * K
    return lfilter([1, -2, 1], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=1)


def lufs(x):
    y = kweight(x) ** 2
    blk, hop = int(0.4 * SR), int(0.1 * SR)
    z = np.array([y[:, i:i + blk].mean(axis=1).sum() for i in range(0, y.shape[1] - blk, hop)])
    lk = -0.691 + 10 * np.log10(z + 1e-20)
    z = z[lk > -70]
    rel = -0.691 + 10 * np.log10(z.mean()) - 10
    z = z[-0.691 + 10 * np.log10(z) > rel]
    return -0.691 + 10 * np.log10(z.mean())


# 버스마다 목표 음량(LUFS)으로 맞춰 섞는다 — 귀 대신 숫자로 균형 잡기
LEVEL = {"box": -21, "keys": -24, "low": -27, "kik": -28, "snr": -35, "bel": -38, "crk": -46}
buses = dict(box=box, keys=keys, low=low, kik=kik, snr=snr, bel=bel, crk=crk)
for name, x in buses.items():
    buses[name] = x * 10 ** ((LEVEL[name] - lufs(x)) / 20)

# 리버브(슈뢰더: 콤 4 + 올패스 2, 채널마다 지연 다르게 → 스테레오 폭)
def comb(x, D, g):
    y = x.copy()
    for s in range(D, len(x), D):
        y[s:s + D] += g * y[s - D:s - D + len(y[s:s + D])]
    return y


def allpass(x, D, g):
    y = -g * x
    y[D:] += x[:-D]
    for s in range(D, len(x), D):
        y[s:s + D] += g * y[s - D:s - D + len(y[s:s + D])]
    return y


def reverb(x, rt=2.2):
    out = []
    for c, spread in ((0, 0), (1, 23)):
        ds = [1557 + spread, 1617 + spread, 1491 + spread, 1422 + spread]
        y = sum(comb(x[c], D, 10 ** (-3 * D / (rt * SR))) for D in ds) / 4
        for D in (225 + spread, 556 + spread):
            y = allpass(y, D, 0.5)
        out.append(y)
    return np.stack(out)


send = 0.35 * buses["box"] + 0.25 * buses["keys"] + 0.4 * buses["bel"] + 0.15 * buses["snr"]
send = periodic(filt(butter(2, 5000, "lowpass", fs=SR, output="sos")), send)
wet = periodic(reverb, send)
mix = sum(buses.values()) + 0.45 * wet
mix = periodic(filt(butter(2, 7500, "lowpass", fs=SR, output="sos")), mix)   # 부드러운 마스터 LP

mix *= 10 ** ((TARGET_LUFS - lufs(mix)) / 20)
true_peak = 20 * np.log10(np.abs(resample_poly(mix, 4, 1, axis=1)).max())
assert true_peak <= PEAK_DB, f"true peak {true_peak:.2f} dBFS > {PEAK_DB}"


# ---------- 내보내기 ----------
def write_wav(path, x):
    pcm = (np.clip(x, -1, 1) * 32767).round().astype("<i2").T.copy()
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def aac(src, dst):
    subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "192000", src, dst], check=True)


base = os.path.join(HERE, "xmas_focus_loop_draft")
write_wav(base + ".wav", mix)
aac(base + ".wav", base + ".m4a")
with tempfile.TemporaryDirectory() as tmp:     # 두 바퀴 미리듣기: wav 단계에서 이어붙여 이음매를 그대로 들려준다
    write_wav(os.path.join(tmp, "x2.wav"), np.concatenate([mix, mix], axis=1))
    aac(os.path.join(tmp, "x2.wav"), base + "_x2.m4a")

# 이음매 검사: 끝→처음 샘플 차이가 곡 안의 보통 샘플 간 차이 범위 안인지
d = np.abs(np.diff(mix, axis=1))
seam = np.abs(mix[:, 0] - mix[:, -1]).max()
print(f"length {N / SR:.2f}s ({BARS} bars @ {BPM} BPM), loudness {lufs(mix):.1f} LUFS, true peak {true_peak:.1f} dBFS")
print(f"seam jump {seam:.5f} vs in-song sample diff p50 {np.percentile(d, 50):.5f} / p99.9 {np.percentile(d, 99.9):.5f}")

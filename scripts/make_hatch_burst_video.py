#!/usr/bin/env python3
"""부화 버스트 영상(HEVC+알파) 생성: 원본 mp4 → ios/Eggtimer/Resources/HatchBurst.mov

    python3 scripts/make_hatch_burst_video.py

원본(images/eggs/hatch_burst_video/source_hatcho_prebirth_smooth.mp4)은 단색 배경(#25232A)
h264 영상이다. 예전엔 ffmpeg `colorkey=0x25232A:0.10`로 알파를 만들었는데, 검은 외곽선과
배경 사이의 H.264 번짐(배경 거리 0.03~0.10)까지 지워 밝은 테마에서 선에 구멍이 났다.

그래서 프레임마다 직접 알파를 만든다.
- 테두리에서 시작하는 flood fill로만 지운다(안쪽 그림은 배경색과 비슷해도 안 지운다).
- 배경보다 **어두운** 픽셀(외곽선·그늘과 배경의 섞임)은 노이즈만 지운다: 거리 ≤ DARK_TOL.
- 배경보다 **밝은** 픽셀(폭발 빛 번짐)은 예전 colorkey와 같은 거리 ≤ BRIGHT_TOL로 지운다.
  (빛 번짐을 불투명으로 남기면 파스텔 위에 회색 얼룩이 된다 → 예전 동작 유지)
- 배경 노이즈로 남은 작은 조각(배경과 가까운 색만으로 된 덩어리)은 버린다.
- 투명 픽셀 RGB=0(premultiply) — 안 하면 앱 배경 위에 회색 판이 더해진다(README ⚠️).
"""
import math
import os
import shutil
import subprocess
import sys
import tempfile
from collections import deque
from multiprocessing import Pool

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "images", "eggs", "hatch_burst_video", "source_hatcho_prebirth_smooth.mp4")
OUT = os.path.join(ROOT, "ios", "Eggtimer", "Resources", "HatchBurst.mov")

CROP = "606:566:167:672"   # crack PNG(590×566)와 같은 좌표계·같은 세로. README 참고.
UNIT = 255 * math.sqrt(3)  # ffmpeg colorkey 거리 단위(RGB 유클리드 / 최대 거리)
DARK_TOL = 0.025 * UNIT    # 배경 노이즈 0.00~0.02 / 외곽선 섞임 0.03~
BRIGHT_TOL = 0.10 * UNIT   # 예전 colorkey 값(빛 번짐 처리 유지)
ENCLOSED_TOL, ENCLOSED_MIN = 0.025 * UNIT, 30   # 막힌 안쪽 배경(실측: 배경 주머니 최소거리 ≤0.023, 그림 틈 ≥0.03)
SPECK_MAX_D = 0.06 * UNIT  # 덩어리 전체가 이 거리 안이면 그림이 아니라 노이즈


def luma(r, g, b):
    return 0.299 * r + 0.587 * g + 0.114 * b


def make_alpha(path: str) -> dict:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    raw = im.tobytes()
    n = w * h
    # 테두리는 전부 배경(README: 단색) → 네 귀퉁이 평균을 배경색으로
    corners = [((3 * w + 3) * 3), ((3 * w + w - 4) * 3), (((h - 4) * w + 3) * 3), (((h - 4) * w + w - 4) * 3)]
    bg = tuple(sum(raw[c + k] for c in corners) // 4 for k in range(3))
    lb = luma(*bg)

    d = [0.0] * n
    removable = bytearray(n)
    for i in range(n):
        r, g, b = raw[3 * i], raw[3 * i + 1], raw[3 * i + 2]
        di = math.sqrt((r - bg[0]) ** 2 + (g - bg[1]) ** 2 + (b - bg[2]) ** 2)
        d[i] = di
        removable[i] = di <= (DARK_TOL if luma(r, g, b) < lb else BRIGHT_TOL)

    clear = bytearray(n)   # 1 = 투명

    def flood(seeds):
        q = deque(i for i in seeds if removable[i] and not clear[i])
        for i in q:
            clear[i] = 1
        while q:
            i = q.popleft()
            x = i % w
            for j in (i - 1 if x else -1, i + 1 if x < w - 1 else -1, i - w, i + w):
                if 0 <= j < n and removable[j] and not clear[j]:
                    clear[j] = 1
                    q.append(j)

    flood([x for x in range(w)] + [(h - 1) * w + x for x in range(w)]
          + [y * w for y in range(h)] + [y * w + w - 1 for y in range(h)])

    def components(pred):
        seen = bytearray(n)
        for s in range(n):
            if seen[s] or not pred(s):
                continue
            comp, q = [], deque([s])
            seen[s] = 1
            while q:
                i = q.popleft()
                comp.append(i)
                x = i % w
                for j in (i - 1 if x else -1, i + 1 if x < w - 1 else -1, i - w, i + w):
                    if 0 <= j < n and not seen[j] and pred(j):
                        seen[j] = 1
                        q.append(j)
            yield comp

    # 막힌 안쪽 배경(광선·파편 사이에 갇힌 배경+빛 번짐): 지울 수 있는 덩어리 중 크고,
    # 거의 배경색인 픽셀을 품은 것만. 알 금 틈의 진갈색(최소 거리 0.07)이나 선 안 몇 px 틈은 그림으로 남긴다.
    enclosed = 0
    for comp in list(components(lambda i: removable[i] and not clear[i])):
        if len(comp) >= ENCLOSED_MIN and min(d[i] for i in comp) <= ENCLOSED_TOL:
            for i in comp:
                clear[i] = 1
            enclosed += len(comp)

    # 남은 불투명 조각 중 배경 노이즈(전부 배경 가까운 색)는 버린다. 작은 반짝이는 밝아서 남는다.
    specks = 0
    for comp in list(components(lambda i: not clear[i])):
        if max(d[i] for i in comp) <= SPECK_MAX_D:
            for i in comp:
                clear[i] = 1
            specks += len(comp)

    out = bytearray(n * 4)
    for i in range(n):
        if not clear[i]:
            out[4 * i:4 * i + 3] = raw[3 * i:3 * i + 3]
            out[4 * i + 3] = 255
        # 투명은 RGBA 전부 0 (premultiply)
    Image.frombytes("RGBA", (w, h), bytes(out)).save(path)
    return {"frame": os.path.basename(path), "bg": bg, "enclosed": enclosed, "specks": specks,
            "opaque": n - sum(clear)}


def main():
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg가 필요하다 (brew install ffmpeg)")
    tmp = tempfile.mkdtemp(prefix="hatchburst_")
    try:
        subprocess.run(["ffmpeg", "-v", "error", "-i", SRC, "-vf", f"crop={CROP}",
                        os.path.join(tmp, "f%03d.png")], check=True)
        frames = sorted(os.path.join(tmp, f) for f in os.listdir(tmp))
        assert len(frames) == 168, f"프레임 수 {len(frames)} ≠ 168"
        with Pool() as pool:
            stats = pool.map(make_alpha, frames)
        for s in stats:
            if s["enclosed"] or s["specks"]:
                print(f"  {s['frame']}: bg={s['bg']} enclosed -{s['enclosed']}px specks -{s['specks']}px")
        assert all(max(abs(a - b) for a, b in zip(s["bg"], (0x25, 0x23, 0x2A))) <= 3 for s in stats), "배경색이 #25232A가 아님"
        subprocess.run([
            "ffmpeg", "-v", "error", "-framerate", "60", "-i", os.path.join(tmp, "f%03d.png"),
            "-vf", "premultiply=inplace=1,format=bgra",
            "-c:v", "hevc_videotoolbox", "-alpha_quality", "0.6", "-q:v", "45", "-tag:v", "hvc1",
            "-allow_sw", "1", "-an", "-y", OUT], check=True)
    finally:
        shutil.rmtree(tmp)
    print(f"wrote {os.path.relpath(OUT, ROOT)} ({os.path.getsize(OUT) / 1e6:.2f} MB)")


if __name__ == "__main__":
    main()

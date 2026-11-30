#!/usr/bin/env python3
"""
크리스마스 월드 그림 → 앱 에셋(Assets.xcassets).

1) 캐릭터 10종 × 3단계 × idle/action(60장)
   - 원본: images/final-character/{slug}/{slug}_stage{1-3}_{idle|action}.png (불투명 베이지 배경)
   - 배경 제거: 테두리에서 시작하는 flood fill(흰 털처럼 배경과 비슷한 안쪽 색은 보존).
     남은 조각 중 테두리에 닿은 것·아주 작은 점은 버린다(CLAUDE.md 2026-07-22 교훈).
   - 정렬: 단계마다 idle의 알파 bbox 아래-가운데를 기준점으로 잡고, action은 같은 이동량을 쓴다
     (codex가 idle을 고쳐 action을 만들었으니 원본 좌표 관계 = 의도한 점프·자세).
     6장을 캐릭터 공통 캔버스에 올려 크기가 같게 → CreatureArtTests가 강제.
   - 기존 캐릭터와 같이 캔버스 높이 660px로 맞춘다.
2) 선물상자 6단계(부화 그릇) → giftbox_stage{1-6}
   - 알 crack 에셋과 같은 590×566 캔버스·바닥선(y=548)·가운데(x=295.5).
   - 6장에 같은 변환 하나를 써서 단계 사이 상자가 튀지 않게 한다. 1단계 상자 높이 = 알 높이(400px).
3) 선물상자 부화 버스트 7프레임 → giftbox_burst_{1-7}
   - 그릇과 **같은 변환**(배율·기준점). 조각이 그릇 밖으로 날아가므로 그릇 캔버스를 사방으로 같은 만큼
     늘린 캔버스에 올린다 → 앱은 가운데만 맞추면 상자가 그릇 자리 그대로다(HatchBurstFrames.displaySize).
   - 선물상자 그림은 배경 제거 뒤 바깥 2px 테두리를 "탈색"한다(defringe): 검은 외곽선과 베이지 배경이 섞인
     밝은 픽셀이 어두운 배경 위에서 흰 줄로 보였다.

사용: python3 scripts/make_christmas_assets.py
"""
import json
import math
import os
import sys
from collections import deque

from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "ios", "Eggtimer", "Assets.xcassets")
CHAR_SRC = os.path.join(ROOT, "images", "final-character")
BOX_SRC = os.path.join(ROOT, "images", "eggs", "giftbox_opening_6_stage")
BURST_SRC = os.path.join(ROOT, "images", "eggs", "giftbox_burst_7_frame")
BURST_MARGIN = 8       # 버스트 캔버스: 7프레임 내용 전체 + 이만큼 여백

# 원본 폴더명 → 에셋 접두사(= CreatureSpecies.imageVariants)
CHARACTERS = {
    "red_nose_penguin": "RedNosePenguin",
    "santa_penguin": "SantaPenguin",
    "elf_penguin": "ElfPenguin",
    "gift_box_penguin": "GiftBoxPenguin",
    "snowman_slime": "SnowmanSlime",
    "little_ember": "LittleEmber",
    "arctic_fox": "ArcticFox",
    "gingerbread_chick": "GingerbreadChick",
    "snowy_owl": "SnowyOwl",
    "polar_bear": "PolarBear",
}

TOLERANCE = 40         # 배경으로 볼 색 거리
# 선물상자 흔들림 표시(흰 괄호 선)는 흰색이 배경 베이지와 거리 37뿐이라 40이면 지워지고 회색 테두리만 남는다.
BOX_TOLERANCE = 30
MIN_SPECK = 24         # 이보다 작은 조각(px)은 노이즈로 버림
# 고리(북극곰 3단계 아우라)처럼 테두리와 막힌 안쪽 배경: 배경색과 거의 같은(≤8) 덩어리가 이만큼 크면
# 그 자리도 배경으로 보고 같은 방식으로 지운다. 그늘진 흰 털도 배경과 ≤8인 덩어리를 만든다(북극곰 2단계 action,
# 눈올빼미 3단계 idle: 최대 441px). 진짜 막힌 배경은 1,204px 이상이라 1000으로 가른다.
ENCLOSED_TOL, ENCLOSED_MIN = 8, 1000
CANVAS_H = 660         # 기존 캐릭터 에셋 높이
PAD_SIDE, PAD_TOP, PAD_BOTTOM = 24, 16, 14   # 기존 에셋 바닥 여백 14px

EGG_CANVAS = (590, 566)
EGG_BOTTOM, EGG_CENTER_X, EGG_HEIGHT = 548, 295.5, 400


def remove_background(src: Image.Image, tolerance: int = TOLERANCE, defringe: bool = False) -> Image.Image:
    im = src.convert("RGBA")
    w, h = im.size
    px = im.load()
    corners = [px[3, 3], px[w - 4, 3], px[3, h - 4], px[w - 4, h - 4]]
    br, bgc, bb = (sum(c[i] for c in corners) // 4 for i in range(3))
    tol2 = tolerance * tolerance

    def dist2(p):
        return (p[0] - br) ** 2 + (p[1] - bgc) ** 2 + (p[2] - bb) ** 2

    seen = bytearray(w * h)

    def flood(seeds):
        q = deque(seeds)
        while q:
            x, y = q.popleft()
            i = y * w + x
            if seen[i]:
                continue
            seen[i] = 1
            r, g, b, _ = px[x, y]
            if dist2((r, g, b)) > tol2:
                continue
            px[x, y] = (r, g, b, 0)
            if x > 0: q.append((x - 1, y))
            if x < w - 1: q.append((x + 1, y))
            if y > 0: q.append((x, y - 1))
            if y < h - 1: q.append((x, y + 1))

    flood([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])

    # 막힌 안쪽 배경 찾기: 배경색과 거의 같은 픽셀 덩어리 중 큰 것만 씨앗으로.
    cleared = im.getchannel("A").histogram()[0]
    tight2, mark = ENCLOSED_TOL * ENCLOSED_TOL, bytearray(w * h)
    for sy in range(h):
        for sx in range(w):
            i0 = sy * w + sx
            if mark[i0] or seen[i0] or dist2(px[sx, sy]) > tight2:
                continue
            comp, q = [], deque([(sx, sy)])
            mark[i0] = 1
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    j = ny * w + nx
                    if 0 <= nx < w and 0 <= ny < h and not mark[j] and not seen[j] and dist2(px[nx, ny]) <= tight2:
                        mark[j] = 1
                        q.append((nx, ny))
            if len(comp) >= ENCLOSED_MIN:
                flood(comp)
    enclosed = im.getchannel("A").histogram()[0] - cleared
    if enclosed:   # 털을 배경으로 오인하면 여기 숫자가 튄다 → 빨강 배경 위에서 확인
        print(f"  enclosed bg: {os.path.basename(getattr(src, 'filename', '?'))} -{enclosed}px")

    # 남은 조각: 테두리에 닿거나 아주 작으면 버린다.
    label = bytearray(w * h)
    for sy in range(h):
        for sx in range(w):
            if label[sy * w + sx] or px[sx, sy][3] == 0:
                continue
            comp, touches = [], False
            q = deque([(sx, sy)])
            label[sy * w + sx] = 1
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                if x in (0, w - 1) or y in (0, h - 1):
                    touches = True
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not label[ny * w + nx] and px[nx, ny][3]:
                        label[ny * w + nx] = 1
                        q.append((nx, ny))
            if touches or len(comp) < MIN_SPECK:
                for x, y in comp:
                    r, g, b, _ = px[x, y]
                    px[x, y] = (r, g, b, 0)
    if defringe:
        remove_fringe(im, (br, bgc, bb))
    return im


def remove_fringe(im: Image.Image, bg: tuple) -> None:
    """바깥 2px 테두리(투명에서 4방향 거리 1~2)의 배경색 섞임을 걷어낸다.
    섞인 픽셀 c = a·fg + (1-a)·bg 라고 보고, fg = 반경 3 안의 더 안쪽 픽셀 중 배경과 가장 먼 색,
    a = (c-bg)를 (fg-bg)에 투영한 비율 → 색은 fg, 불투명도는 a. 검은 외곽선의 밝은 섞임은 반투명 검정이 된다.
    c가 bg→fg 직선에서 멀면(흰 흔들림 선·눈송이처럼 원래 밝은 그림) 섞임이 아니므로 건드리지 않는다."""
    px = im.load()
    w, h = im.size
    n4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
    depth = {}
    frontier = [(x, y) for y in range(1, h - 1) for x in range(1, w - 1)
                if px[x, y][3] and any(px[x + dx, y + dy][3] == 0 for dx, dy in n4)]
    for d in (1, 2, 3):
        for q in frontier:
            depth[q] = d
        nxt = set()
        for x, y in frontier:
            for dx, dy in n4:
                q = (x + dx, y + dy)
                if 0 < q[0] < w - 1 and 0 < q[1] < h - 1 and q not in depth and px[q][3]:
                    nxt.add(q)
        frontier = list(nxt)

    def far(p):
        return sum((p[i] - bg[i]) ** 2 for i in range(3))

    def luma(p):
        return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]

    new = {}
    for (x, y), d in depth.items():
        if d == 3:
            continue
        inner = []
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                q = (x + dx, y + dy)
                if 0 <= q[0] < w and 0 <= q[1] < h and px[q][3] and depth.get(q, 3) > d:
                    inner.append(px[q])
        if not inner:
            continue
        fg = max(inner, key=far)
        nn = far(fg)
        if nn < 30 * 30:          # 안쪽 색도 배경과 비슷 → 섞임 비율을 못 믿는다, 그대로 둔다
            continue
        c = px[x, y]
        a = min(1.0, max(0.0, sum((c[i] - bg[i]) * (fg[i] - bg[i]) for i in range(3)) / nn))
        off = sum((c[i] - (bg[i] + a * (fg[i] - bg[i]))) ** 2 for i in range(3))
        # 검은 외곽선 옆의 무채색 밝은 픽셀은 섞임 직선에서 벗어나도(배경보다 밝은 흰 테) 걷어낸다.
        halo = luma(fg) < 80 and max(c[:3]) - min(c[:3]) < 30
        if off > 24 * 24 and not halo:   # 섞임이 아니라 원래 그런 색(흰 흔들림 선·크림 반짝임·빨강 리본), 보존
            continue
        new[(x, y)] = fg[:3] + (round(a * 255),)
    for q, v in new.items():
        px[q] = v


def write_imageset(name: str, im: Image.Image) -> None:
    d = os.path.join(ASSETS, f"{name}.imageset")
    os.makedirs(d, exist_ok=True)
    im.save(os.path.join(d, f"{name}.png"))
    contents = {
        "images": [
            {"filename": f"{name}.png", "idiom": "universal", "scale": "1x"},
            {"idiom": "universal", "scale": "2x"},
            {"idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(d, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
        f.write("\n")


PACK_META = os.path.join(CHAR_SRC, "_penguin_pack", "animation.json")
# 산타는 따로 받은 반짝눈 팩 v1(2026-11-30)으로 교체됐다 — 기준점도 그 팩 것을 쓴다.
PACK_META_BY_SLUG = {"santa_penguin": os.path.join(CHAR_SRC, "_santa_pack", "animation.json")}
PACK_KEY = {"red_nose_penguin": "red_nose", "santa_penguin": "santa",
            "elf_penguin": "elf", "gift_box_penguin": "gift"}


def make_pack_character(slug: str, prefix: str) -> None:
    """사용자 펭귄 팩(현재 v5, animation.json의 version): 512×512 투명 PNG, 종마다 세 단계가 같은 기준점(anchor_px, 발 밑)에 이미 정렬돼 있고
    성장 크기도 그림 안에 들어 있다. → 배경 제거·단계별 재정렬 없이 9장(3단계 × idle/action/action2)을
    **같은 상자**로 잘라 정렬을 그대로 지키고, 기준점을 캔버스 가운데에 둔다."""
    poses = ("idle", "action", "action2")
    frames = {(s, p): Image.open(os.path.join(CHAR_SRC, slug, f"{slug}_stage{s}_{p}.png")).convert("RGBA")
              for s in (1, 2, 3) for p in poses}
    anchors = json.load(open(PACK_META_BY_SLUG.get(slug, PACK_META)))["characters"][PACK_KEY[slug]]["stages"]
    ax = anchors["1"]["anchor_px"][0]
    assert all(anchors[k]["anchor_px"][0] == ax for k in ("2", "3")), f"{slug}: 단계별 기준점이 다름"
    boxes = [im.getchannel("A").getbbox() for im in frames.values()]
    left, top = min(b[0] for b in boxes), min(b[1] for b in boxes)
    right, bottom = max(b[2] for b in boxes), max(b[3] for b in boxes)
    half = max(ax - left, right - ax)
    box = (round(ax - half) - PAD_SIDE, top - PAD_TOP, round(ax + half) + PAD_SIDE, bottom + PAD_BOTTOM)
    W, H = box[2] - box[0], box[3] - box[1]
    out_w = round(W * CANVAS_H / H)
    for (s, p), im in frames.items():
        cropped = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        cropped.paste(im, (-box[0], -box[1]), im)   # 상자가 512 밖으로 나가도 투명으로 채운다
        write_imageset(f"{prefix}Stage{s}{p.capitalize()}", cropped.resize((out_w, CANVAS_H), Image.LANCZOS))
    print(f"{prefix}: canvas {out_w}x{CANVAS_H} (pack, 9 frames)")


def make_character(slug: str, prefix: str) -> None:
    if slug in PACK_KEY and os.path.exists(os.path.join(CHAR_SRC, slug, f"{slug}_stage1_action2.png")):
        return make_pack_character(slug, prefix)
    frames = {}
    for s in (1, 2, 3):
        for pose in ("idle", "action"):
            path = os.path.join(CHAR_SRC, slug, f"{slug}_stage{s}_{pose}.png")
            frames[(s, pose)] = remove_background(Image.open(path))

    # 단계별 기준점 = idle bbox 아래-가운데. action도 같은 이동량.
    placed = {}
    for s in (1, 2, 3):
        ib = frames[(s, "idle")].getchannel("A").getbbox()
        ax, ay = (ib[0] + ib[2]) / 2, ib[3]
        for pose in ("idle", "action"):
            im = frames[(s, pose)]
            b = im.getchannel("A").getbbox()
            placed[(s, pose)] = (im.crop(b), b[0] - ax, b[1] - ay)   # 기준점 기준 좌상단

    half_w = max(max(abs(dx), abs(dx + c.width)) for c, dx, _ in placed.values())
    top = min(dy for _, _, dy in placed.values())
    bottom = max(dy + c.height for c, _, dy in placed.values())
    W = int(2 * half_w + 2 * PAD_SIDE)
    H = int(bottom - top + PAD_TOP + PAD_BOTTOM)
    scale = CANVAS_H / H
    out_w = round(W * scale)

    for (s, pose), (crop, dx, dy) in placed.items():
        canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        canvas.paste(crop, (round(W / 2 + dx), round(H - PAD_BOTTOM - bottom + dy)), crop)
        final = canvas.resize((out_w, CANVAS_H), Image.LANCZOS)
        write_imageset(f"{prefix}Stage{s}{pose.capitalize()}", final)
    print(f"{prefix}: canvas {out_w}x{CANVAS_H}")


def make_giftbox() -> None:
    def load(folder, name):
        return remove_background(Image.open(os.path.join(folder, name)), BOX_TOLERANCE, defringe=True)

    frames = [load(BOX_SRC, f"giftbox_stage{i}.png") for i in range(1, 7)]
    b1 = frames[0].getchannel("A").getbbox()
    scale = EGG_HEIGHT / (b1[3] - b1[1])
    ax, ay = (b1[0] + b1[2]) / 2, b1[3]

    def place(im, size, ox=0, oy=0):
        """그릇 변환: 1단계 상자 아래-가운데 → (EGG_CENTER_X, EGG_BOTTOM), 배율 scale. (ox, oy) = 그릇 캔버스 위치."""
        big = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        canvas = Image.new("RGBA", size, (0, 0, 0, 0))
        canvas.paste(big, (ox + round(EGG_CENTER_X - ax * scale), oy + round(EGG_BOTTOM - ay * scale)), big)
        b = canvas.getchannel("A").getbbox()
        # 잘림 검사: 내용이 캔버스 가장자리에 닿으면 실패.
        assert b[0] > 0 and b[1] > 0 and b[2] < size[0] and b[3] < size[1], b
        return canvas

    vessel = [place(im, EGG_CANVAS) for im in frames]
    for i, canvas in enumerate(vessel, start=1):
        write_imageset(f"giftbox_stage{i}", canvas)
    print(f"giftbox: scale {scale:.3f}, 6 stages on {EGG_CANVAS}")

    # 버스트: 7프레임 내용 전체가 들어가게 그릇 캔버스를 사방으로 같은 만큼 늘린다.
    burst = [load(BURST_SRC, f"giftbox_burst_{i}.png") for i in range(1, 8)]
    boxes = [im.getchannel("A").getbbox() for im in burst]
    x0 = EGG_CENTER_X + (min(b[0] for b in boxes) - ax) * scale
    x1 = EGG_CENTER_X + (max(b[2] for b in boxes) - ax) * scale
    y0 = EGG_BOTTOM + (min(b[1] for b in boxes) - ay) * scale
    y1 = EGG_BOTTOM + (max(b[3] for b in boxes) - ay) * scale
    mx = max(0, math.ceil(-x0), math.ceil(x1 - EGG_CANVAS[0])) + BURST_MARGIN
    my = max(0, math.ceil(-y0), math.ceil(y1 - EGG_CANVAS[1])) + BURST_MARGIN
    size = (EGG_CANVAS[0] + 2 * mx, EGG_CANVAS[1] + 2 * my)
    placed = [place(im, size, mx, my) for im in burst]
    # 자가검사: 1프레임(= 6단계 상자 원본)의 그릇 자리 = 6단계 그릇 에셋, 픽셀까지 같다.
    same = ImageChops.difference(placed[0].crop((mx, my, mx + EGG_CANVAS[0], my + EGG_CANVAS[1])), vessel[5])
    assert same.getbbox() is None, f"burst 1 != giftbox_stage6 at {same.getbbox()}"
    for i, canvas in enumerate(placed, start=1):
        write_imageset(f"giftbox_burst_{i}", canvas)
    print(f"giftbox burst: 7 frames on {size} (vessel {EGG_CANVAS} at +{mx},+{my})")


if __name__ == "__main__":
    only = sys.argv[1:]
    for slug, prefix in CHARACTERS.items():
        if not only or slug in only:
            make_character(slug, prefix)
    if not only or "giftbox" in only:
        make_giftbox()
